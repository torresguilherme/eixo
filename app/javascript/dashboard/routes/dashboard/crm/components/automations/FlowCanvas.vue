<script setup>
import { computed, ref } from 'vue';
import FlowCanvasNode from './FlowCanvasNode.vue';
import {
  computeEdges,
  layoutSteps,
  orderByPosition,
} from 'dashboard/helper/crm/automationFlowPayload';

// The graph view of a Salesbot flow. It edits the same top-level step list the runtime
// walks: nodes are the steps, positioned by their saved coordinates, and edges are derived
// from the list (fall-through to the next step, or a goto jump to a named step). Dragging a
// node moves it and the new top-to-bottom order becomes the step order; dragging from a
// node's connect handle onto another node makes the first flow into the second.
defineProps({
  actionTypes: { type: Array, required: true },
  actionDropdownValues: { type: Function, required: true },
  getConditionDropdownValues: { type: Function, default: () => () => [] },
});

const steps = defineModel({ type: Array, required: true });

// Node geometry, mirrored from the card's Tailwind classes (w-72) and a nominal height used
// for edge anchors and hit-testing. The card's real height varies; a nominal height keeps
// the arrows close enough without measuring the DOM.
const NODE_WIDTH = 288;
const NODE_HEIGHT = 160;
const GRID = 20;
const REFLOW_GAP = 180;
const VIEWPORT_HEIGHT = 520;
const CANVAS_WIDTH = 900;
const CANVAS_HEIGHT = 1200;

const viewportStyle = { height: `${VIEWPORT_HEIGHT}px` };
const canvasStyle = {
  width: `${CANVAS_WIDTH}px`,
  height: `${CANVAS_HEIGHT}px`,
};

// Ensures every top-level step has coordinates as soon as the canvas mounts.
steps.value = layoutSteps(steps.value);

const nodes = computed(() => steps.value);
const edges = computed(() => computeEdges(steps.value));

const selectedKey = ref(null);
const connectFromKey = ref(null);
const pointer = ref({ x: 0, y: 0 });
const dragState = ref(null);

const byKey = key => nodes.value.find(step => step.stepKey === key);

// The corners an edge leaves and enters, so arrows read top-to-bottom.
const anchorFor = step => ({
  x: (step.positionX || 0) + NODE_WIDTH / 2,
  y: (step.positionY || 0) + NODE_HEIGHT,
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

// Recomputes y coordinates so nodes stack in list order without overlapping.
const reflow = list =>
  list.map((step, index) => ({ ...step, positionY: index * REFLOW_GAP }));

const onDragMove = event => {
  const drag = dragState.value;
  if (!drag) return;
  const target = byKey(drag.key);
  if (!target) return;
  target.positionX = snap(drag.originX + (event.clientX - drag.startX));
  target.positionY = snap(drag.originY + (event.clientY - drag.startY));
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
  dragState.value = {
    key: step.stepKey,
    startX: event.clientX,
    startY: event.clientY,
    originX: step.positionX || 0,
    originY: step.positionY || 0,
  };
  window.addEventListener('pointermove', onDragMove);
  window.addEventListener('pointerup', onDragEnd);
};

const onConnectMove = event => {
  pointer.value = { x: event.clientX, y: event.clientY };
};

// Finds the node under the release point, using each node's rectangle.
const nodeAt = (clientX, clientY) =>
  nodes.value.find(step => {
    const left = step.positionX || 0;
    const top = step.positionY || 0;
    return (
      clientX >= left &&
      clientX <= left + NODE_WIDTH &&
      clientY >= top &&
      clientY <= top + NODE_HEIGHT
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
  steps.value = reflow(list);
};

const onConnectEnd = event => {
  const from = connectFromKey.value;
  const target = nodeAt(event.clientX, event.clientY);
  connectFromKey.value = null;
  window.removeEventListener('pointermove', onConnectMove);
  window.removeEventListener('pointerup', onConnectEnd);
  if (!from || !target || target.stepKey === from) return;

  connect(from, target.stepKey);
};

const onConnectStart = (step, event) => {
  connectFromKey.value = step.stepKey;
  pointer.value = { x: event.clientX, y: event.clientY };
  window.addEventListener('pointermove', onConnectMove);
  window.addEventListener('pointerup', onConnectEnd);
};

const removeStep = key => {
  steps.value = steps.value.filter(step => step.stepKey !== key);
};
</script>

<template>
  <div
    class="relative overflow-auto bg-n-alpha-black1 border rounded-xl border-n-weak"
    :style="viewportStyle"
  >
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
            edge.kind === 'jump' ? 'url(#flow-arrow-jump)' : 'url(#flow-arrow)'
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
      </svg>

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
      />
    </div>
  </div>
</template>
