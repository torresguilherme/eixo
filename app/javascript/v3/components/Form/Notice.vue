<script setup>
defineProps({
  message: { type: String, default: '' },
  tone: {
    type: String,
    default: 'error',
    validator: value => ['error', 'info'].includes(value),
  },
});
</script>

<template>
  <!-- The live region stays in the page, so a screen reader hears the text when it changes.
       While it is empty, the negative margin cancels the gap of the form around it. -->
  <div
    :role="tone === 'error' ? 'alert' : 'status'"
    :class="{ '-mt-5': !message }"
  >
    <p
      v-if="message"
      class="px-3 py-2.5 m-0 text-sm leading-5 border rounded-lg"
      :class="
        tone === 'error'
          ? 'border-n-ruby-6 bg-n-ruby-3 text-n-ruby-11'
          : 'border-n-weak bg-n-alpha-2 text-n-slate-12'
      "
    >
      {{ message }}
      <slot />
    </p>
  </div>
</template>
