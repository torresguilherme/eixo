<script setup>
import {
  computed,
  nextTick,
  onBeforeUnmount,
  onMounted,
  ref,
  watch,
} from 'vue';
import { useEventListener } from '@vueuse/core';
import { useI18n } from 'vue-i18n';
import FlowCanvasNode from './FlowCanvasNode.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import {
  computeEdges,
  layoutSteps,
} from 'dashboard/helper/crm/automationFlowPayload';
import {
  connectSteps,
  disconnectAfter,
  fitTransform,
} from 'dashboard/helper/crm/flowGraph';

// The visual editor of a Salesbot flow. Blocks are the flow's top-level steps; their
// coordinates are only the drawing, so moving a block never changes what the flow does. The
// links are the order the runtime walks: a block continues to the one after it, a jump goes
// to its named step, an end stops. Dragging from a block's handle onto another block makes
// that block run next; clicking a link offers to remove it, which inserts an end step.
defineProps({
  actionTypes: { type: Array, default: () => [] },
  addOptions: { type: Array, default: () => [] },
  triggerLabel: { type: String, default: '' },
  // stepKey → 'error' | 'warning', from the pre-save checks.
  issueLevels: { type: Object, default: () => ({}) },
});

const steps = defineModel({ type: Array, required: true });
const selectedKey = defineModel('selected', { type: String, default: null });

const { t } = useI18n();

const NODE_WIDTH = 256;
const FALLBACK_HEIGHT = 84;
const ROW_GAP = 56;
const START_X = 80;
const START_Y = 140;
const TRIGGER_HEIGHT = 48;
const DRAG_THRESHOLD = 4;
const MIN_SCALE = 0.4;
const MAX_SCALE = 1.6;

const viewportRef = ref(null);
const scale = ref(1);
const pan = ref({ x: 0, y: 0 });
const heights = ref({});
const gesture = ref(null);
const pointer = ref({ x: 0, y: 0 });
const dropKey = ref(null);
const selectedEdge = ref(null);
const paletteOpen = ref(false);

const nodes = computed(() =>
  layoutSteps(steps.value, { centerX: START_X, startY: START_Y })
);
const nodeHeight = key => heights.value[key] || FALLBACK_HEIGHT;
const byKey = key => nodes.value.find(step => step.stepKey === key);

// Links in runtime order: fall-through to the next block, or the jump of a goto.
const edges = computed(() => computeEdges(nodes.value));

const bottomOf = step => ({
  x: step.positionX + NODE_WIDTH / 2,
  y: step.positionY + nodeHeight(step.stepKey),
});
const topOf = step => ({
  x: step.positionX + NODE_WIDTH / 2,
  y: step.positionY,
});

const curve = (start, end) => {
  const bend = Math.max(40, Math.abs(end.y - start.y) / 2);
  if (end.y > start.y) {
    return `M ${start.x} ${start.y} C ${start.x} ${start.y + bend}, ${end.x} ${end.y - bend}, ${end.x} ${end.y}`;
  }
  // A link back up leaves to the side so it does not cross the blocks in between.
  const side = Math.max(start.x, end.x) + NODE_WIDTH / 2 + 40;
  return `M ${start.x} ${start.y} C ${start.x} ${start.y + 60}, ${side} ${start.y + 60}, ${side} ${(start.y + end.y) / 2} S ${end.x} ${end.y - 60}, ${end.x} ${end.y}`;
};

const edgePath = edge =>
  curve(bottomOf(byKey(edge.from)), topOf(byKey(edge.to)));

const edgeMidpoint = edge => {
  const start = bottomOf(byKey(edge.from));
  const end = topOf(byKey(edge.to));
  return { x: (start.x + end.x) / 2, y: (start.y + end.y) / 2 };
};

const firstNode = computed(() => nodes.value[0]);
const triggerBox = computed(() => {
  const first = firstNode.value;
  const x = first ? first.positionX : START_X;
  const y = first
    ? first.positionY - TRIGGER_HEIGHT - ROW_GAP
    : START_Y - TRIGGER_HEIGHT - ROW_GAP;
  return { x, y };
});

const bounds = computed(() => {
  const boxes = nodes.value.map(step => ({
    minX: step.positionX,
    minY: step.positionY,
    maxX: step.positionX + NODE_WIDTH,
    maxY: step.positionY + nodeHeight(step.stepKey),
  }));
  boxes.push({
    minX: triggerBox.value.x,
    minY: triggerBox.value.y,
    maxX: triggerBox.value.x + NODE_WIDTH,
    maxY: triggerBox.value.y + TRIGGER_HEIGHT,
  });
  return boxes.reduce((all, box) => ({
    minX: Math.min(all.minX, box.minX),
    minY: Math.min(all.minY, box.minY),
    maxX: Math.max(all.maxX, box.maxX),
    maxY: Math.max(all.maxY, box.maxY),
  }));
});

// The SVG layer must cover every block and the side bend of upward links.
const layerSize = computed(() => ({
  width: Math.max(bounds.value.maxX + NODE_WIDTH + 200, 1200),
  height: Math.max(bounds.value.maxY + 200, 800),
}));

const layerStyle = computed(() => ({
  width: `${layerSize.value.width}px`,
  height: `${layerSize.value.height}px`,
  transform: `translate(${pan.value.x}px, ${pan.value.y}px) scale(${scale.value})`,
  transformOrigin: '0 0',
}));

const toCanvas = (clientX, clientY) => {
  const rect = viewportRef.value?.getBoundingClientRect();
  if (!rect) return { x: clientX, y: clientY };
  return {
    x: (clientX - rect.left - pan.value.x) / scale.value,
    y: (clientY - rect.top - pan.value.y) / scale.value,
  };
};

const nodeAt = point =>
  nodes.value.find(
    step =>
      point.x >= step.positionX &&
      point.x <= step.positionX + NODE_WIDTH &&
      point.y >= step.positionY &&
      point.y <= step.positionY + nodeHeight(step.stepKey)
  );

const setPosition = (key, x, y) => {
  steps.value = steps.value.map(step =>
    step.stepKey === key
      ? { ...step, positionX: Math.round(x), positionY: Math.round(y) }
      : step
  );
};

// Steps without saved coordinates get the drawn ones the first time they are moved or
// arranged, so a template opens tidy and then keeps whatever the author does.
const materialize = () => {
  if (
    steps.value.every(
      step => Number.isFinite(step.positionX) && Number.isFinite(step.positionY)
    )
  )
    return;
  steps.value = nodes.value.map(step => ({ ...step }));
};

const stopGesture = () => {
  gesture.value = null;
  dropKey.value = null;
};

const onPointerMove = event => {
  const state = gesture.value;
  if (!state) return;
  if (state.type === 'pan') {
    pan.value = {
      x: state.originX + (event.clientX - state.startX),
      y: state.originY + (event.clientY - state.startY),
    };
    return;
  }
  const point = toCanvas(event.clientX, event.clientY);
  if (state.type === 'node') {
    const moved = Math.hypot(
      event.clientX - state.startX,
      event.clientY - state.startY
    );
    if (!state.dragging && moved < DRAG_THRESHOLD) return;
    if (!state.dragging) {
      state.dragging = true;
      materialize();
    }
    setPosition(
      state.key,
      state.originX + point.x - state.pointX,
      state.originY + point.y - state.pointY
    );
    return;
  }
  if (state.type === 'connect') {
    pointer.value = point;
    const target = nodeAt(point);
    dropKey.value =
      target && target.stepKey !== state.key ? target.stepKey : null;
  }
};

const onPointerUp = () => {
  const state = gesture.value;
  if (state?.type === 'connect' && dropKey.value) {
    steps.value = connectSteps(steps.value, state.key, dropKey.value);
  }
  stopGesture();
};

// Window listeners, so a drag keeps following the pointer outside the block; they do
// nothing while no gesture is running.
useEventListener(window, 'pointermove', onPointerMove);
useEventListener(window, 'pointerup', onPointerUp);
useEventListener(window, 'pointercancel', stopGesture);

const startGesture = state => {
  gesture.value = state;
};

const onNodePointerdown = (step, event) => {
  if (event.button !== 0) return;
  selectedKey.value = step.stepKey;
  selectedEdge.value = null;
  const point = toCanvas(event.clientX, event.clientY);
  startGesture({
    type: 'node',
    key: step.stepKey,
    startX: event.clientX,
    startY: event.clientY,
    pointX: point.x,
    pointY: point.y,
    originX: step.positionX,
    originY: step.positionY,
    dragging: false,
  });
};

const onConnectStart = (step, event) => {
  selectedEdge.value = null;
  pointer.value = toCanvas(event.clientX, event.clientY);
  startGesture({ type: 'connect', key: step.stepKey });
};

const onBackgroundPointerdown = event => {
  if (
    event.button !== 0 ||
    event.target.closest('[data-flow-node],[data-flow-ui]')
  )
    return;
  selectedKey.value = null;
  selectedEdge.value = null;
  paletteOpen.value = false;
  startGesture({
    type: 'pan',
    startX: event.clientX,
    startY: event.clientY,
    originX: pan.value.x,
    originY: pan.value.y,
  });
};

const zoomAround = (factor, clientX, clientY) => {
  const rect = viewportRef.value.getBoundingClientRect();
  const next = Math.min(MAX_SCALE, Math.max(MIN_SCALE, scale.value * factor));
  const localX = clientX - rect.left;
  const localY = clientY - rect.top;
  pan.value = {
    x: localX - ((localX - pan.value.x) / scale.value) * next,
    y: localY - ((localY - pan.value.y) / scale.value) * next,
  };
  scale.value = Math.round(next * 100) / 100;
};

// Ctrl/Cmd + wheel (and trackpad pinch) zooms around the pointer; a plain wheel pans.
const onWheel = event => {
  event.preventDefault();
  if (event.ctrlKey || event.metaKey) {
    zoomAround(event.deltaY < 0 ? 1.1 : 1 / 1.1, event.clientX, event.clientY);
    return;
  }
  pan.value = { x: pan.value.x - event.deltaX, y: pan.value.y - event.deltaY };
};

const zoomButton = factor => {
  const rect = viewportRef.value.getBoundingClientRect();
  zoomAround(factor, rect.left + rect.width / 2, rect.top + rect.height / 2);
};

const fitView = () => {
  const rect = viewportRef.value?.getBoundingClientRect();
  if (!rect) return;
  const result = fitTransform(bounds.value, rect);
  scale.value = result.scale;
  pan.value = result.pan;
};

// Restacks every block in a single column in runtime order, using real heights.
const arrange = () => {
  let cursor = START_Y;
  steps.value = steps.value.map(step => {
    const placed = { ...step, positionX: START_X, positionY: cursor };
    cursor += nodeHeight(step.stepKey) + ROW_GAP;
    return placed;
  });
  nextTick(fitView);
};

// Adds a block after the selected one (or at the end), drawn just below it.
const addStep = option => {
  paletteOpen.value = false;
  const fresh = option.build();
  const anchorIndex = steps.value.findIndex(
    step => step.stepKey === selectedKey.value
  );
  const anchor =
    anchorIndex === -1
      ? nodes.value[nodes.value.length - 1]
      : nodes.value[anchorIndex];
  const placed = {
    ...fresh,
    positionX: anchor ? anchor.positionX : START_X,
    positionY: anchor
      ? anchor.positionY + nodeHeight(anchor.stepKey) + ROW_GAP
      : START_Y,
  };
  materialize();
  const list = [...steps.value];
  list.splice(anchorIndex === -1 ? list.length : anchorIndex + 1, 0, placed);
  steps.value = list;
  selectedKey.value = placed.stepKey;
};

const removeLink = edge => {
  steps.value = disconnectAfter(steps.value, edge.from);
  selectedEdge.value = null;
};

const onKeyMove = (step, [dx, dy]) => {
  materialize();
  const current = byKey(step.stepKey);
  setPosition(step.stepKey, current.positionX + dx, current.positionY + dy);
};

const setHeight = (key, height) => {
  if (!height || heights.value[key] === height) return;
  heights.value = { ...heights.value, [key]: height };
};

const zoomLabel = computed(() => `${Math.round(scale.value * 100)}%`);

// Fits the drawing once the blocks have reported their heights, and again when an empty
// flow gets its first blocks (a template).
let fittedFor = 0;
watch(
  () => steps.value.length,
  count => {
    if (count && !fittedFor) {
      fittedFor = count;
      setTimeout(fitView, 120);
    }
    if (!count) fittedFor = 0;
  }
);

onMounted(() => {
  if (steps.value.length) {
    fittedFor = steps.value.length;
    setTimeout(fitView, 120);
  }
});

onBeforeUnmount(stopGesture);

defineExpose({ fitView, arrange });
</script>

<template>
  <div
    ref="viewportRef"
    class="relative w-full h-full overflow-hidden bg-n-background"
    :class="gesture?.type === 'pan' ? 'cursor-grabbing' : 'cursor-default'"
    @pointerdown="onBackgroundPointerdown"
    @wheel="onWheel"
  >
    <div
      class="absolute inset-0 pointer-events-none opacity-60 [background-image:radial-gradient(rgb(var(--slate-6))_1px,transparent_1px)]"
      :style="{
        backgroundSize: `${20 * scale}px ${20 * scale}px`,
        backgroundPosition: `${pan.x}px ${pan.y}px`,
      }"
    />

    <div class="absolute top-0 left-0" :style="layerStyle">
      <svg
        class="absolute top-0 left-0 overflow-visible"
        :width="layerSize.width"
        :height="layerSize.height"
      >
        <defs>
          <marker
            id="flow-arrow"
            viewBox="0 0 10 10"
            refX="9"
            refY="5"
            markerWidth="7"
            markerHeight="7"
            orient="auto-start-reverse"
          >
            <path d="M 0 0 L 10 5 L 0 10 z" class="fill-n-slate-9" />
          </marker>
          <marker
            id="flow-arrow-jump"
            viewBox="0 0 10 10"
            refX="9"
            refY="5"
            markerWidth="7"
            markerHeight="7"
            orient="auto-start-reverse"
          >
            <path d="M 0 0 L 10 5 L 0 10 z" class="fill-n-amber-9" />
          </marker>
        </defs>
        <path
          v-if="firstNode"
          :d="
            curve(
              {
                x: triggerBox.x + NODE_WIDTH / 2,
                y: triggerBox.y + TRIGGER_HEIGHT,
              },
              topOf(firstNode)
            )
          "
          fill="none"
          class="stroke-n-slate-8"
          stroke-width="1.5"
          marker-end="url(#flow-arrow)"
        />
        <g v-for="edge in edges" :key="`${edge.from}-${edge.to}`">
          <path
            :d="edgePath(edge)"
            fill="none"
            stroke-width="1.5"
            :stroke-dasharray="edge.kind === 'jump' ? '6 4' : null"
            :class="[
              edge.kind === 'jump' ? 'stroke-n-amber-9' : 'stroke-n-slate-8',
              selectedEdge?.from === edge.from ? 'stroke-n-brand' : '',
            ]"
            :marker-end="
              edge.kind === 'jump'
                ? 'url(#flow-arrow-jump)'
                : 'url(#flow-arrow)'
            "
          />
          <path
            v-if="edge.kind === 'flow'"
            :d="edgePath(edge)"
            fill="none"
            stroke="transparent"
            stroke-width="14"
            data-flow-ui
            class="cursor-pointer [pointer-events:stroke]"
            @pointerdown.stop="
              selectedEdge = edge;
              selectedKey = null;
            "
          />
        </g>
        <path
          v-if="gesture?.type === 'connect'"
          :d="curve(bottomOf(byKey(gesture.key)), pointer)"
          fill="none"
          class="stroke-n-brand"
          stroke-width="1.5"
          stroke-dasharray="4 4"
        />
      </svg>

      <div
        data-flow-ui
        class="absolute flex items-center w-64 gap-2 px-3 border rounded-lg bg-n-surface-2 border-n-weak"
        :style="{
          left: `${triggerBox.x}px`,
          top: `${triggerBox.y}px`,
          height: `${TRIGGER_HEIGHT}px`,
        }"
        @pointerdown.stop="selectedKey = null"
      >
        <i class="i-lucide-play size-4 shrink-0 text-n-brand" />
        <div class="flex flex-col min-w-0">
          <span class="text-xs text-n-slate-11">{{
            t('CRM.AUTOMATIONS.CANVAS.TRIGGER')
          }}</span>
          <span class="text-sm font-medium truncate text-n-slate-12">{{
            triggerLabel
          }}</span>
        </div>
      </div>

      <FlowCanvasNode
        v-for="(step, index) in nodes"
        :key="step.stepKey"
        :step="step"
        :index="index"
        :action-types="actionTypes"
        :selected="selectedKey === step.stepKey"
        :drop-target="dropKey === step.stepKey"
        :issue-level="issueLevels[step.stepKey] || ''"
        @body-pointerdown="onNodePointerdown(step, $event)"
        @connect-start="onConnectStart(step, $event)"
        @resize="setHeight(step.stepKey, $event)"
        @key-move="onKeyMove(step, $event)"
        @select="selectedKey = step.stepKey"
      />

      <div
        v-if="selectedEdge"
        data-flow-ui
        class="absolute -translate-x-1/2 -translate-y-1/2"
        :style="{
          left: `${edgeMidpoint(selectedEdge).x}px`,
          top: `${edgeMidpoint(selectedEdge).y}px`,
        }"
        @pointerdown.stop
      >
        <Button
          :label="t('CRM.AUTOMATIONS.CANVAS.REMOVE_LINK')"
          icon="i-lucide-unlink"
          color="ruby"
          size="xs"
          @click="removeLink(selectedEdge)"
        />
      </div>
    </div>

    <div
      data-flow-ui
      class="absolute flex items-start gap-2 top-3 start-3"
      @pointerdown.stop
    >
      <div class="relative">
        <Button
          :label="t('CRM.AUTOMATIONS.CANVAS.ADD_STEP')"
          icon="i-lucide-plus"
          color="slate"
          size="sm"
          :aria-expanded="paletteOpen"
          @click="paletteOpen = !paletteOpen"
        />
        <div
          v-if="paletteOpen"
          class="absolute z-30 flex flex-col w-56 gap-0.5 p-1 mt-1 border rounded-lg shadow-md top-full start-0 bg-n-surface-2 border-n-weak"
          role="menu"
        >
          <p class="px-2 pt-1 pb-1.5 mb-0 text-xs text-n-slate-11">
            {{
              selectedKey
                ? t('CRM.AUTOMATIONS.CANVAS.ADD_AFTER_SELECTED')
                : t('CRM.AUTOMATIONS.CANVAS.ADD_AT_END')
            }}
          </p>
          <button
            v-for="option in addOptions"
            :key="option.key"
            type="button"
            role="menuitem"
            class="flex items-center gap-2 px-2 py-1.5 text-sm text-start rounded-md text-n-slate-12 hover:bg-n-alpha-2 focus-visible:bg-n-alpha-2 focus:outline-none"
            @click="addStep(option)"
          >
            <i :class="option.icon" class="size-4 text-n-slate-11" />
            {{ t(`CRM.AUTOMATIONS.STEPS.ADD_${option.key.toUpperCase()}`) }}
          </button>
        </div>
      </div>
      <Button
        v-if="nodes.length > 1"
        :label="t('CRM.AUTOMATIONS.CANVAS.ARRANGE')"
        icon="i-lucide-rows-3"
        color="slate"
        variant="faded"
        size="sm"
        @click="arrange"
      />
    </div>

    <div
      data-flow-ui
      class="absolute flex items-center gap-1 p-1 border rounded-lg bottom-3 end-3 bg-n-surface-2 border-n-weak"
      @pointerdown.stop
    >
      <Button
        icon="i-lucide-minus"
        color="slate"
        variant="ghost"
        size="xs"
        :aria-label="t('CRM.AUTOMATIONS.CANVAS.ZOOM_OUT')"
        :title="t('CRM.AUTOMATIONS.CANVAS.ZOOM_OUT')"
        @click="zoomButton(1 / 1.2)"
      />
      <span
        class="w-12 text-xs text-center tabular-nums text-n-slate-11"
        aria-live="polite"
      >
        {{ zoomLabel }}
      </span>
      <Button
        icon="i-lucide-plus"
        color="slate"
        variant="ghost"
        size="xs"
        :aria-label="t('CRM.AUTOMATIONS.CANVAS.ZOOM_IN')"
        :title="t('CRM.AUTOMATIONS.CANVAS.ZOOM_IN')"
        @click="zoomButton(1.2)"
      />
      <Button
        icon="i-lucide-scan"
        color="slate"
        variant="ghost"
        size="xs"
        :aria-label="t('CRM.AUTOMATIONS.CANVAS.ZOOM_RESET')"
        :title="t('CRM.AUTOMATIONS.CANVAS.ZOOM_RESET')"
        @click="fitView"
      />
    </div>

    <p
      v-if="!nodes.length"
      class="absolute inset-x-0 mb-0 text-sm text-center pointer-events-none top-1/2 text-n-slate-11"
    >
      {{ t('CRM.AUTOMATIONS.CANVAS.EMPTY') }}
    </p>
  </div>
</template>
