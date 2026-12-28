<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import { useStore } from 'vuex';
import Icon from 'dashboard/components-next/icon/Icon.vue';

defineProps({
  title: { type: String, default: '' },
  description: { type: String, default: '' },
});

const { t } = useI18n();
const stages = computed(() => [
  { label: t('LOGIN.BRAND.STAGES.SERVICE'), icon: 'i-lucide-messages-square' },
  { label: t('LOGIN.BRAND.STAGES.DEAL'), icon: 'i-lucide-columns-3' },
  { label: t('LOGIN.BRAND.STAGES.PROPOSAL'), icon: 'i-lucide-file-text' },
  { label: t('LOGIN.BRAND.STAGES.PAYMENT'), icon: 'i-lucide-qr-code' },
  { label: t('LOGIN.BRAND.STAGES.FINANCE'), icon: 'i-lucide-wallet' },
]);

const store = useStore();
const config = computed(() => store.getters['globalConfig/get'] || {});
</script>

<template>
  <div
    class="min-h-dvh bg-[#fbfaf7] dark:bg-[#0A121B] lg:grid lg:grid-cols-[minmax(26rem,1fr)_minmax(0,1fr)]"
  >
    <main
      class="mx-auto flex min-h-dvh w-full max-w-[38rem] flex-col px-6 py-7 sm:px-12 sm:py-10 xl:px-20"
    >
      <header>
        <img
          :src="config.logo"
          :alt="config.installationName"
          class="block h-8 w-auto dark:hidden"
        />
        <img
          :src="config.logoDark || config.logo"
          :alt="config.installationName"
          class="hidden h-8 w-auto dark:block"
        />
      </header>

      <div class="my-auto w-full py-12 sm:py-16 motion-safe:animate-fade-in-up">
        <header v-if="title" class="mb-7">
          <h1
            class="font-interDisplay text-[2rem] font-semibold leading-tight tracking-[-0.04em] text-[#172A3B] dark:text-[#E9E5DC] sm:text-[2.5rem]"
          >
            {{ title }}
          </h1>
          <p
            v-if="description"
            class="mb-0 mt-3 text-sm leading-6 text-n-slate-11"
          >
            {{ description }}
          </p>
        </header>
        <slot />
      </div>

      <footer
        v-if="config.termsURL || config.privacyURL"
        class="flex flex-wrap gap-x-5 gap-y-2 border-t border-n-weak pt-4 text-xs text-n-slate-11"
      >
        <a
          v-if="config.termsURL"
          :href="config.termsURL"
          class="underline underline-offset-4"
        >
          {{ $t('LOGIN.BRAND.TERMS') }}
        </a>
        <a
          v-if="config.privacyURL"
          :href="config.privacyURL"
          class="underline underline-offset-4"
        >
          {{ $t('LOGIN.BRAND.PRIVACY') }}
        </a>
      </footer>
    </main>

    <aside
      class="sticky top-0 hidden h-dvh min-w-0 overflow-y-auto bg-[#172A3B] text-[#E9E5DC] lg:flex"
      aria-labelledby="auth-journey"
    >
      <div class="mx-auto my-auto w-full max-w-[40rem] px-10 py-12 xl:px-20">
        <h2
          id="auth-journey"
          class="mb-9 max-w-[16ch] text-balance font-interDisplay text-[2.25rem] font-medium leading-[1.12] tracking-[-0.045em] xl:text-[3.25rem]"
        >
          {{ $t('LOGIN.BRAND.JOURNEY') }}
        </h2>
        <ol class="relative m-0 list-none border-y border-white/20 p-0">
          <li
            v-for="(stage, index) in stages"
            :key="stage.icon"
            class="relative flex min-h-14 items-center gap-4 border-white/15 py-2 text-sm font-medium last:border-b-0 [&:not(:last-child)]:border-b"
          >
            <span
              aria-hidden="true"
              class="relative grid size-9 shrink-0 place-items-center rounded-lg border border-white/20 bg-[#172A3B] text-[#F2A65A]"
            >
              <Icon :icon="stage.icon" class="size-[1.0625rem]" />
            </span>
            <span>{{ stage.label }}</span>
            <span
              v-if="index < stages.length - 1"
              aria-hidden="true"
              class="absolute bottom-0 start-[1.0625rem] h-2 w-px bg-[#F2A65A]/70"
            />
          </li>
          <li
            aria-hidden="true"
            class="pointer-events-none absolute inset-x-0 top-0 h-px origin-left bg-[#F2A65A] rtl:origin-right motion-safe:animate-auth-axis"
          />
        </ol>
      </div>
    </aside>
  </div>
</template>
