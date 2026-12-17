<script setup>
import { computed, onBeforeUnmount, ref, watch } from 'vue';
import FlowCanvasNode from './FlowCanvasNode.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import {
  computeEdges,
  layoutSteps,
  orderByPosition,
  AUTO_LAYOUT_CENTER_X,
  AUTO_LAYOUT_START_Y,
} from 'dashboard/helper/crm/automationFlowPayload';

// The graph view of a Salesbot flow. It edits the same top-level step list the runtime
// walks: nodes are the steps, positioned by their saved coordinates, and edges are derived
// from the list (fall-through to the next step, or a goto jump to a named step). Dragging a
// node moves it and the new top-to-bottom order becomes the step order; dragging from a
// node's connect handle onto another node makes the first flow into the second. New steps
// are added from the toolbar palette, so an empty flow has a way in without leaving the graph.
defineProps({
  actionTypes: { type: Array, required: true },
  actionDropdownValues: { type: Function, required: true },
  getConditionDropdownValues: { type: Function, default: () => () => [] },
  // The step kinds the palette offers, each `{ key, icon, color, build }` where `build`
  // returns a fresh step. The editor owns the vocabulary and passes it down.
  addOptions: { type: Array, default: () => [] },
  // The human label of the event that starts the flow, drawn as the trigger card above the
  // first step so the graph reads as "when this happens, then these steps".
  triggerLabel: { type: String, default: '' },
  // The events the trigger card offers, so the starting event can be changed from the canvas
  // itself rather than only from the settings column.
  eventOptions: { type: Array, default: () => [] },
});

const steps = defineModel({ type: Array, required: true });
// Two-way event binding: the trigger card edits the same `eventName` the form holds.
const eventName = defineModel('eventName', { type: String, default: '' });

// Node geometry. The width matches the card's Tailwind class (w-72); the height is only a
// fallback used until the node reports its real height (see `measuredHeights`), because a
// step's card grows with its editor and the arrows must meet the real bottom edge.
const NODE_WIDTH = 288;
const FALLBACK_NODE_HEIGHT = 160;
const GRID = 20;
const STACK_GAP = 72;
const CANVAS_WIDTH = 1400;
const CANVAS_HEIGHT = 2000;

const MIN_SCALE = 0.4;
const MAX_SCALE = 1.6;
const ZOOM_STEP = 0.1;

// The fixed trigger card drawn above the first step. Its height is constant (a single row),
// so the canvas can size the arrow to the first node's real top edge.
const TRIGGER_Y = 40;
const TRIGGER_HEIGHT = 56;

// Steps that arrived without a saved position. Their coordinates are ours to compute, so the
// canvas can restack them once their real heights are known; a step the user placed keeps
// its own coordinates untouched.
const autoPlacedKeys = new Set(
  steps.value
    .filter(step => !Number.isFinite(step.positionY))
    .map(step => step.stepKey)
);

const nodes = computed(() => layoutSteps(steps.value));
const edges = computed(() => computeEdges(nodes.value));

// The trigger card sits above the first node, centered on the same column. The arrow from
// the trigger to the first step is drawn from the trigger's bottom to the node's top.
const triggerCenterX = AUTO_LAYOUT_CENTER_X + NODE_WIDTH / 2;
const firstNode = computed(() => nodes.value[0]);

const selectedKey = ref(null);
const connectFromKey = ref(null);
const pointer = ref({ x: 0, y: 0 });
const dragState = ref(null);
// Whether the toolbar "add step" palette is open. Closed by default so the canvas is unobstructed.
const paletteOpen = ref(false);
// When the palette was opened from a node's inline "+", the index the new step inserts at;
// null means append at the end.
const insertAtIndex = ref(null);

// Zoom and pan, applied as a transform on the canvas layer so screen coordinates from the
// pointer events must be mapped back into canvas space before they hit-test or position.
const scale = ref(1);
const pan = ref({ x: 0, y: 0 });
const panState = ref(null);

const viewportRef = ref(null);

const clampScale = value =>
  Math.min(MAX_SCALE, Math.max(MIN_SCALE, Math.round(value * 100) / 100));

const canvasStyle = computed(() => ({
  width: `${CANVAS_WIDTH}px`,
  height: `${CANVAS_HEIGHT}px`,
  transform: `translate(${pan.value.x}px, ${pan.value.y}px) scale(${scale.value})`,
  transformOrigin: '0 0',
}));

// The real rendered height of each node, reported by FlowCanvasNode, keyed by step key.
// Used so an outgoing edge leaves the true bottom of the card rather than a nominal one.
const measuredHeights = ref({});

const nodeHeight = step =>
  measuredHeights.value[step.stepKey] || FALLBACK_NODE_HEIGHT;

// Restacks the nodes whose position we own so each sits below the previous one by its real
// height. Manually placed nodes keep their coordinates and are left out of the stack. It
// returns a new array so callers can hand a single finished value to the model: reading
// `steps.value` right after writing it would still see the previous value until the parent
// round-trips, and a second write in the same tick would then emit that stale list.
const restacked = list => {
  let cursor = AUTO_LAYOUT_START_Y;
  return list.map(step => {
    if (!autoPlacedKeys.has(step.stepKey)) return step;
    const placed = {
      ...step,
      positionX: AUTO_LAYOUT_CENTER_X,
      positionY: cursor,
    };
    cursor += nodeHeight(step) + STACK_GAP;
    return placed;
  });
};

const setNodeHeight = (key, height) => {
  if (!height || measuredHeights.value[key] === height) return;
  measuredHeights.value = { ...measuredHeights.value, [key]: height };
  steps.value = restacked(steps.value);
};

// A step added after mount (from the list editor or a connect) lands without coordinates.
// Register it as ours and restack, so it appears in the same column as the others.
watch(
  () => steps.value.map(step => step.stepKey).join(','),
  () => {
    let changed = false;
    steps.value.forEach(step => {
      if (
        !Number.isFinite(step.positionY) &&
        !autoPlacedKeys.has(step.stepKey)
      ) {
        autoPlacedKeys.add(step.stepKey);
        changed = true;
      }
    });
    if (changed) steps.value = restacked(steps.value);
  }
);

const byKey = key => nodes.value.find(step => step.stepKey === key);

// Maps a screen point back into canvas space, undoing the pan/scale transform.
const toCanvasPoint = (clientX, clientY) => {
  const rect = viewportRef.value?.getBoundingClientRect();
  if (!rect) return { x: clientX, y: clientY };
  const localX = clientX - rect.left;
  const localY = clientY - rect.top;
  return {
    x: (localX - pan.value.x) / scale.value,
    y: (localY - pan.value.y) / scale.value,
  };
};

// The corners an edge leaves and enters, so arrows read top-to-bottom and touch the card.
const anchorFor = step => ({
  x: (step.positionX || 0) + NODE_WIDTH / 2,
  y: (step.positionY || 0) + nodeHeight(step),
});
const entryFor = step => ({
  x: (step.positionX || 0) + NODE_WIDTH / 2,
  y: step.positionY || 0,
});

// A short vertical curve between two anchors. A jump that goes back up bows out to the side
// so it does not sit on the forward edge.
const edgePath = (from, to) => {
  const start = anchorFor(from);
  const end = entryFor(to);
  const goingUp = end.y < start.y;
  const offset = goingUp ? NODE_WIDTH / 2 : 0;
  const midY = (start.y + end.y) / 2;
  return `M ${start.x} ${start.y} C ${start.x + offset} ${midY}, ${end.x + offset} ${midY}, ${end.x} ${end.y}`;
};

const snap = value => Math.round(value / GRID) * GRID;

const onDragMove = event => {
  const drag = dragState.value;
  if (!drag) return;
  const target = byKey(drag.key);
  if (!target) return;
  const point = toCanvasPoint(event.clientX, event.clientY);
  target.positionX = snap(drag.originX + (point.x - drag.startX));
  target.positionY = snap(drag.originY + (point.y - drag.startY));
};

const onDragEnd = () => {
  dragState.value = null;
  window.removeEventListener('pointermove', onDragMove);
  window.removeEventListener('pointerup', onDragEnd);
  // The list order follows the vertical layout, so the runtime walks the flow top-down.
  steps.value = orderByPosition(steps.value);
};

const onDragStart = (step, event) => {
  selectedKey.value = step.stepKey;
  // Once a node is dragged, its position is the user's, so the auto-restack must not move it.
  autoPlacedKeys.delete(step.stepKey);
  const point = toCanvasPoint(event.clientX, event.clientY);
  dragState.value = {
    key: step.stepKey,
    startX: point.x,
    startY: point.y,
    originX: step.positionX || 0,
    originY: step.positionY || 0,
  };
  window.addEventListener('pointermove', onDragMove);
  window.addEventListener('pointerup', onDragEnd);
};

const onConnectMove = event => {
  pointer.value = toCanvasPoint(event.clientX, event.clientY);
};

// Finds the node under a canvas point, using each node's rectangle and its real height.
const nodeAt = (x, y) =>
  nodes.value.find(step => {
    const left = step.positionX || 0;
    const top = step.positionY || 0;
    return (
      x >= left &&
      x <= left + NODE_WIDTH &&
      y >= top &&
      y <= top + nodeHeight(step)
    );
  });

// Makes `from` flow into `to`. When `to` already follows `from`, nothing changes. Otherwise
// the steps are reordered so `to` sits right after `from` (compiling to list order, which is
// all the runtime needs), then re-stacked so the canvas stays readable.
const connect = (fromKey, toKey) => {
  const list = [...steps.value];
  const fromIndex = list.findIndex(step => step.stepKey === fromKey);
  const toIndex = list.findIndex(step => step.stepKey === toKey);
  if (fromIndex === -1 || toIndex === -1 || toIndex === fromIndex + 1) return;

  const [moved] = list.splice(toIndex, 1);
  list.splice(fromIndex + 1, 0, moved);
  steps.value = restacked(list);
};

const onConnectEnd = event => {
  const from = connectFromKey.value;
  const point = toCanvasPoint(event.clientX, event.clientY);
  const target = nodeAt(point.x, point.y);
  connectFromKey.value = null;
  window.removeEventListener('pointermove', onConnectMove);
  window.removeEventListener('pointerup', onConnectEnd);
  if (!from || !target || target.stepKey === from) return;

  connect(from, target.stepKey);
};

const onConnectStart = (step, event) => {
  connectFromKey.value = step.stepKey;
  pointer.value = toCanvasPoint(event.clientX, event.clientY);
  window.addEventListener('pointermove', onConnectMove);
  window.addEventListener('pointerup', onConnectEnd);
};

const removeStep = key => {
  steps.value = steps.value.filter(step => step.stepKey !== key);
};

// Appends or inserts a fresh step of the chosen kind. `insertAtIndex` is set when the "+"
// between nodes was used; otherwise new steps go to the end. The new step has no saved
// position, so `layoutSteps` and `restacked` place it in the flow.
const addStep = option => {
  const step = option.build();
  autoPlacedKeys.add(step.stepKey);
  paletteOpen.value = false;
  const at = insertAtIndex.value;
  insertAtIndex.value = null;
  const base = [...steps.value];
  const list =
    at === null
      ? [...base, step]
      : [...base.slice(0, at), step, ...base.slice(at)];
  steps.value = restacked(layoutSteps(list));
};

// Opens the palette to insert a step right after the node at `index`.
const openPaletteAfter = index => {
  insertAtIndex.value = index + 1;
  paletteOpen.value = true;
};

// Opens the palette to append at the end (the toolbar button).
const openPaletteAtEnd = () => {
  insertAtIndex.value = null;
  paletteOpen.value = !paletteOpen.value;
};

// Panning: hold the empty background (not a node) and move the pointer.
const onPanMove = event => {
  const state = panState.value;
  if (!state) return;
  pan.value = {
    x: state.originX + (event.clientX - state.startX),
    y: state.originY + (event.clientY - state.startY),
  };
};

const onPanEnd = () => {
  panState.value = null;
  window.removeEventListener('pointermove', onPanMove);
  window.removeEventListener('pointerup', onPanEnd);
};

const onBackgroundPointerDown = event => {
  // Ignore drags that start on a node; those belong to the node itself.
  if (event.target !== event.currentTarget) return;
  panState.value = {
    startX: event.clientX,
    startY: event.clientY,
    originX: pan.value.x,
    originY: pan.value.y,
  };
  selectedKey.value = null;
  window.addEventListener('pointermove', onPanMove);
  window.addEventListener('pointerup', onPanEnd);
};

const zoomBy = delta => {
  scale.value = clampScale(scale.value + delta);
};

const resetView = () => {
  scale.value = 1;
  pan.value = { x: 0, y: 0 };
};

onBeforeUnmount(() => {
  window.removeEventListener('pointermove', onDragMove);
  window.removeEventListener('pointerup', onDragEnd);
  window.removeEventListener('pointermove', onConnectMove);
  window.removeEventListener('pointerup', onConnectEnd);
  window.removeEventListener('pointermove', onPanMove);
  window.removeEventListener('pointerup', onPanEnd);
});
</script>

<template>
  <div class="relative flex flex-col h-full min-h-[420px]">
    <div
      ref="viewportRef"
      class="relative grow overflow-hidden border rounded-lg bg-n-alpha-black1 border-n-weak cursor-grab"
      @pointerdown="onBackgroundPointerDown"
    >
      <div
        class="absolute z-20 flex items-center gap-1 px-1 py-0.5 border rounded-lg shadow-sm top-3 start-3 bg-n-surface-1/95 border-n-weak backdrop-blur-sm"
      >
        <Button
          :label="$t('CRM.AUTOMATIONS.CANVAS.ADD_STEP')"
          icon="i-lucide-plus"
          color="blue"
          variant="faded"
          xs
          @click="openPaletteAtEnd"
        />
      </div>

      <div
        v-if="paletteOpen"
        class="absolute z-30 flex flex-col gap-1 p-2 border rounded-lg shadow-md top-13 start-3 bg-n-surface-1 border-n-weak"
      >
        <span
          v-if="insertAtIndex !== null"
          class="px-1 text-[10px] uppercase text-n-slate-11"
        >
          {{
            $t('CRM.AUTOMATIONS.CANVAS.INSERT_AFTER', {
              index: insertAtIndex,
            })
          }}
        </span>
        <Button
          v-for="option in addOptions"
          :key="option.key"
          type="button"
          :color="option.color"
          :icon="option.icon"
          :label="$t(`CRM.AUTOMATIONS.STEPS.ADD_${option.key.toUpperCase()}`)"
          faded
          sm
          class="justify-start"
          @click="addStep(option)"
        />
      </div>

      <div
        class="absolute z-20 flex items-center gap-1 px-1 py-0.5 border rounded-lg shadow-sm bottom-3 end-3 bg-n-surface-1/95 border-n-weak backdrop-blur-sm"
      >
        <Button
          icon="i-lucide-zoom-out"
          color="slate"
          variant="faded"
          xs
          :aria-label="$t('CRM.AUTOMATIONS.CANVAS.ZOOM_OUT')"
          @click="zoomBy(-ZOOM_STEP)"
        />
        <span
          class="min-w-12 px-2 text-xs text-center tabular-nums text-n-slate-11"
        >
          {{
            $t('CRM.AUTOMATIONS.CANVAS.ZOOM_LEVEL', {
              percent: Math.round(scale * 100),
            })
          }}
        </span>
        <Button
          icon="i-lucide-zoom-in"
          color="slate"
          variant="faded"
          xs
          :aria-label="$t('CRM.AUTOMATIONS.CANVAS.ZOOM_IN')"
          @click="zoomBy(ZOOM_STEP)"
        />
        <Button
          icon="i-lucide-maximize"
          color="slate"
          variant="faded"
          xs
          :aria-label="$t('CRM.AUTOMATIONS.CANVAS.ZOOM_RESET')"
          @click="resetView"
        />
      </div>
      <div class="relative" :style="canvasStyle">
        <svg class="absolute inset-0 pointer-events-none w-full h-full">
          <defs>
            <marker
              id="flow-arrow"
              viewBox="0 0 10 10"
              refX="9"
              refY="5"
              markerWidth="6"
              markerHeight="6"
              orient="auto-start-reverse"
            >
              <path d="M 0 0 L 10 5 L 0 10 z" class="fill-n-slate-9" />
            </marker>
            <marker
              id="flow-arrow-jump"
              viewBox="0 0 10 10"
              refX="9"
              refY="5"
              markerWidth="6"
              markerHeight="6"
              orient="auto-start-reverse"
            >
              <path d="M 0 0 L 10 5 L 0 10 z" class="fill-n-amber-9" />
            </marker>
          </defs>
          <path
            v-for="(edge, i) in edges"
            :key="i"
            :d="edgePath(byKey(edge.from), byKey(edge.to))"
            fill="none"
            :class="
              edge.kind === 'jump' ? 'stroke-n-amber-9' : 'stroke-n-slate-7'
            "
            stroke-width="1.5"
            :marker-end="
              edge.kind === 'jump'
                ? 'url(#flow-arrow-jump)'
                : 'url(#flow-arrow)'
            "
          />
          <path
            v-if="connectFromKey"
            :d="`M ${anchorFor(byKey(connectFromKey)).x} ${anchorFor(byKey(connectFromKey)).y} L ${pointer.x} ${pointer.y}`"
            fill="none"
            class="stroke-n-brand"
            stroke-width="1.5"
            stroke-dasharray="4 4"
          />
          <path
            v-if="firstNode"
            :d="`M ${triggerCenterX} ${TRIGGER_Y + TRIGGER_HEIGHT} L ${triggerCenterX} ${entryFor(firstNode).y}`"
            fill="none"
            class="stroke-n-slate-7"
            stroke-width="1.5"
            marker-end="url(#flow-arrow)"
          />
        </svg>

        <div
          class="absolute flex items-center gap-2 px-3 py-2 border rounded-lg shadow-sm w-72 bg-n-brand/10 border-n-brand/30"
          :style="{ left: `${AUTO_LAYOUT_CENTER_X}px`, top: `${TRIGGER_Y}px` }"
        >
          <span
            class="flex items-center justify-center rounded-full size-7 bg-n-brand-solid text-white shrink-0"
          >
            <i class="i-lucide-zap size-4" />
          </span>
          <div class="flex flex-col min-w-0 grow">
            <span class="text-[10px] uppercase text-n-slate-11">
              {{ $t('CRM.AUTOMATIONS.CANVAS.TRIGGER') }}
            </span>
            <!-- The event can be changed right here; the settings column stays in sync through
                 the shared model. Falls back to the plain label when no events are passed. -->
            <Select
              v-if="eventOptions.length"
              v-model="eventName"
              :options="eventOptions"
              :aria-label="$t('CRM.AUTOMATIONS.CANVAS.TRIGGER')"
            />
            <span v-else class="text-sm font-medium truncate text-n-slate-12">
              {{ triggerLabel }}
            </span>
          </div>
        </div>

        <FlowCanvasNode
          v-for="(step, index) in nodes"
          :key="step.stepKey"
          v-model="steps[index]"
          :index="index"
          :action-types="actionTypes"
          :action-dropdown-values="actionDropdownValues"
          :get-condition-dropdown-values="getConditionDropdownValues"
          :available-labels="nodes.map(node => node.label).filter(Boolean)"
          :selected="selectedKey === step.stepKey"
          :connecting="connectFromKey === step.stepKey"
          @drag-start="onDragStart(step, $event)"
          @connect-start="onConnectStart(step, $event)"
          @select="selectedKey = step.stepKey"
          @remove="removeStep(step.stepKey)"
          @insert-after="openPaletteAfter(index)"
          @resize="setNodeHeight(step.stepKey, $event)"
        />
      </div>

      <p
        v-if="!nodes.length"
        class="absolute inset-0 flex items-center justify-center px-6 text-sm text-center text-n-slate-11"
      >
        {{ $t('CRM.AUTOMATIONS.CANVAS.EMPTY') }}
      </p>
    </div>
  </div>
</template>
