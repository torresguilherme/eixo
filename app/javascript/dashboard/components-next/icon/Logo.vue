<script setup>
import { useAttrs } from 'vue';

const attrs = useAttrs();

// The sidebar brand mark: the EIXO church glyph on its own, without the wordmark.
// The light and dark fills are swapped by theme so the mark stays legible on both
// sidebars. Referenced as plain strings so Vite leaves the public paths untouched.
const logoMarkLight = '/brand-assets/logo_mark.svg';
const logoMarkDark = '/brand-assets/logo_mark_dark.svg';
</script>

<template>
  <img v-bind="attrs" class="dark:hidden" :src="logoMarkLight" alt="" />
  <img v-bind="attrs" class="hidden dark:block" :src="logoMarkDark" alt="" />
</template>
