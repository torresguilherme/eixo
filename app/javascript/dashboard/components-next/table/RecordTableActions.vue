<template>
  <div
    class="flex items-center justify-end gap-1 [&_button]:min-h-8 [&_button]:min-w-8 [&_button:focus-visible]:outline-2 [&_button:focus-visible]:outline-n-brand [@media(pointer:coarse)]:[&_button]:min-h-11 [@media(pointer:coarse)]:[&_button]:min-w-11"
    @click.stop
  >
    <slot />
  </div>
</template>
