<script setup>
import { computed } from 'vue';
import { useStore } from 'vuex';

defineProps({
  title: { type: String, default: '' },
  description: { type: String, default: '' },
});

// A real screen of the product with fictional data, the same file the landing page uses.
const PRODUCT_SCREEN = '/landing/assets/tela-conversas.webp';

const store = useStore();
const globalConfig = computed(() => store.getters['globalConfig/get']);
</script>

<template>
  <div class="flex w-full min-h-screen bg-n-surface-1">
    <main
      class="flex flex-col flex-1 w-full min-w-0 px-6 py-8 sm:px-10 lg:flex-none lg:w-[30rem] xl:w-[36rem] xl:px-16"
    >
      <div class="w-full max-w-sm mx-auto lg:mx-0 xl:mx-auto">
        <img
          :src="globalConfig.logo"
          :alt="globalConfig.installationName"
          class="block w-auto h-8 dark:hidden"
        />
        <img
          :src="globalConfig.logoDark || globalConfig.logo"
          :alt="globalConfig.installationName"
          class="hidden w-auto h-8 dark:block"
        />
      </div>
      <div
        class="flex flex-col flex-1 w-full max-w-sm pt-12 pb-8 mx-auto sm:justify-center sm:pt-8 sm:pb-16 lg:mx-0 xl:mx-auto"
      >
        <header v-if="title" class="mb-8">
          <h1
            class="text-2xl font-medium tracking-tight text-balance font-interDisplay text-n-slate-12"
          >
            {{ title }}
          </h1>
          <p
            v-if="description"
            class="mt-2 mb-0 text-sm leading-6 text-pretty text-n-slate-11"
          >
            {{ description }}
          </p>
        </header>
        <slot />
      </div>
    </main>
    <aside
      class="sticky top-0 flex-col flex-1 hidden h-screen min-w-0 overflow-hidden pt-16 ps-12 xl:pt-20 xl:ps-16 bg-[#172A3B] lg:flex"
    >
      <p
        class="mb-10 max-w-md text-2xl font-normal leading-snug tracking-tight text-pretty pe-10 font-interDisplay xl:mb-12 xl:text-[1.75rem] text-[#E9E5DC]"
      >
        {{ $t('LOGIN.BRAND.TAGLINE') }}
      </p>
      <!-- Cropped by the edge of the window: it shows what the product is, it is not there to be read. -->
      <img
        :src="PRODUCT_SCREEN"
        alt=""
        width="1366"
        height="768"
        class="block max-w-none w-[68rem] h-auto border rounded-lg rtl:self-end border-white/15 2xl:w-[85rem] dark:brightness-75"
      />
    </aside>
  </div>
</template>
