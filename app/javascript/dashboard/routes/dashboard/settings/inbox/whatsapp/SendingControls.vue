<script setup>
import { computed, reactive, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import Input from 'dashboard/components-next/input/Input.vue';
import NextButton from 'dashboard/components-next/button/Button.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';

const props = defineProps({
  policy: { type: Object, required: true },
  isSaving: { type: Boolean, default: false },
});

const emit = defineEmits(['save']);

const MAX_LIMIT = 100000;
const MIN_FAILURES = 2;
const MAX_FAILURES = 100;
const { t, locale } = useI18n();

const form = reactive({});

const reset = policy =>
  Object.assign(form, {
    daily_proactive_limit: policy.daily_proactive_limit ?? '',
    daily_new_contact_limit: policy.daily_new_contact_limit ?? '',
    failure_pause_threshold: policy.failure_pause_threshold ?? '',
    hours_enabled: policy.hours_enabled,
    hours_start: policy.hours_start,
    hours_end: policy.hours_end,
    hours_days: [...policy.hours_days],
    require_consent: policy.require_consent,
  });

reset(props.policy);
// Pausing also refreshes the policy; only a change in these values replaces what is being typed.
watch(
  () => JSON.stringify(Object.keys(form).map(key => props.policy[key])),
  () => reset(props.policy)
);

// 4 January 1970 was a Sunday, day 0 for the server.
const weekdays = computed(() =>
  Array.from({ length: 7 }, (_, day) => ({
    day,
    label: new Intl.DateTimeFormat(locale.value.replace('_', '-'), {
      weekday: 'short',
      timeZone: 'UTC',
    }).format(new Date(Date.UTC(1970, 0, 4 + day))),
  }))
);

const isOutside = (value, min, max) =>
  value !== '' && !(Number.isInteger(value) && value >= min && value <= max);

const errors = computed(() => ({
  daily_proactive_limit: isOutside(form.daily_proactive_limit, 1, MAX_LIMIT)
    ? t('WHATSAPP_CONNECTION.CONTROLS.LIMIT_ERROR')
    : '',
  daily_new_contact_limit: isOutside(form.daily_new_contact_limit, 1, MAX_LIMIT)
    ? t('WHATSAPP_CONNECTION.CONTROLS.LIMIT_ERROR')
    : '',
  failure_pause_threshold: isOutside(
    form.failure_pause_threshold,
    MIN_FAILURES,
    MAX_FAILURES
  )
    ? t('WHATSAPP_CONNECTION.CONTROLS.FAILURES_ERROR', {
        min: MIN_FAILURES,
        max: MAX_FAILURES,
      })
    : '',
  hours:
    form.hours_enabled &&
    (!form.hours_days.length || form.hours_end <= form.hours_start)
      ? t('WHATSAPP_CONNECTION.CONTROLS.HOURS_ERROR')
      : '',
}));

const hasErrors = computed(() => Object.values(errors.value).some(Boolean));

const toggleDay = day => {
  form.hours_days = form.hours_days.includes(day)
    ? form.hours_days.filter(item => item !== day)
    : [...form.hours_days, day].sort();
};

const save = () => {
  if (hasErrors.value) return;
  const orNull = value => (value === '' ? null : value);
  emit('save', {
    ...form,
    daily_proactive_limit: orNull(form.daily_proactive_limit),
    daily_new_contact_limit: orNull(form.daily_new_contact_limit),
    failure_pause_threshold: orNull(form.failure_pause_threshold),
  });
};
</script>

<template>
  <form class="flex flex-col gap-6" novalidate @submit.prevent="save">
    <div class="max-w-prose">
      <h3 class="m-0 text-base font-medium text-n-slate-12">
        {{ t('WHATSAPP_CONNECTION.CONTROLS.TITLE') }}
      </h3>
      <p class="mt-1 mb-0 text-sm leading-6 text-n-slate-11">
        {{ t('WHATSAPP_CONNECTION.CONTROLS.DESCRIPTION') }}
      </p>
    </div>

    <div class="grid items-start max-w-2xl grid-cols-1 gap-5 sm:grid-cols-2">
      <Input
        v-model="form.daily_proactive_limit"
        type="number"
        inputmode="numeric"
        :label="t('WHATSAPP_CONNECTION.CONTROLS.DAILY_LIMIT')"
        :placeholder="t('WHATSAPP_CONNECTION.CONTROLS.NO_LIMIT')"
        :message="
          errors.daily_proactive_limit ||
          t('WHATSAPP_CONNECTION.CONTROLS.DAILY_LIMIT_HINT')
        "
        :message-type="errors.daily_proactive_limit ? 'error' : 'info'"
      />
      <Input
        v-model="form.daily_new_contact_limit"
        type="number"
        inputmode="numeric"
        :label="t('WHATSAPP_CONNECTION.CONTROLS.NEW_CONTACTS')"
        :placeholder="t('WHATSAPP_CONNECTION.CONTROLS.NO_LIMIT')"
        :message="
          errors.daily_new_contact_limit ||
          t('WHATSAPP_CONNECTION.CONTROLS.NEW_CONTACTS_HINT')
        "
        :message-type="errors.daily_new_contact_limit ? 'error' : 'info'"
      />
      <Input
        v-model="form.failure_pause_threshold"
        type="number"
        inputmode="numeric"
        :label="t('WHATSAPP_CONNECTION.CONTROLS.FAILURES')"
        :placeholder="t('WHATSAPP_CONNECTION.CONTROLS.NEVER')"
        :message="
          errors.failure_pause_threshold ||
          t('WHATSAPP_CONNECTION.CONTROLS.FAILURES_HINT')
        "
        :message-type="errors.failure_pause_threshold ? 'error' : 'info'"
      />
    </div>

    <div class="flex items-start gap-3">
      <Switch
        v-model="form.require_consent"
        class="mt-1"
        :aria-label="t('WHATSAPP_CONNECTION.CONTROLS.CONSENT')"
      />
      <div class="max-w-prose">
        <p class="m-0 text-sm font-medium leading-6 text-n-slate-12">
          {{ t('WHATSAPP_CONNECTION.CONTROLS.CONSENT') }}
        </p>
        <p class="m-0 text-sm leading-6 text-n-slate-11">
          {{ t('WHATSAPP_CONNECTION.CONTROLS.CONSENT_HINT') }}
        </p>
      </div>
    </div>

    <div class="flex items-start gap-3">
      <Switch
        v-model="form.hours_enabled"
        class="mt-1"
        :aria-label="t('WHATSAPP_CONNECTION.CONTROLS.HOURS')"
      />
      <div class="min-w-0 max-w-prose">
        <p class="m-0 text-sm font-medium leading-6 text-n-slate-12">
          {{ t('WHATSAPP_CONNECTION.CONTROLS.HOURS') }}
        </p>
        <p class="m-0 text-sm leading-6 text-n-slate-11">
          {{
            t('WHATSAPP_CONNECTION.CONTROLS.HOURS_HINT', {
              timezone: policy.timezone,
            })
          }}
        </p>
        <div v-if="form.hours_enabled" class="flex flex-col gap-3 mt-3">
          <div class="flex flex-wrap gap-1.5">
            <button
              v-for="weekday in weekdays"
              :key="weekday.day"
              type="button"
              class="h-9 px-3 text-sm border rounded-lg focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-n-brand"
              :class="
                form.hours_days.includes(weekday.day)
                  ? 'border-transparent bg-n-brand text-white'
                  : 'border-n-weak text-n-slate-11 hover:bg-n-alpha-1'
              "
              :aria-pressed="form.hours_days.includes(weekday.day)"
              @click="toggleDay(weekday.day)"
            >
              {{ weekday.label }}
            </button>
          </div>
          <div class="flex items-end gap-3">
            <Input
              v-model="form.hours_start"
              type="time"
              class="w-32"
              :label="t('WHATSAPP_CONNECTION.CONTROLS.FROM')"
            />
            <Input
              v-model="form.hours_end"
              type="time"
              class="w-32"
              :label="t('WHATSAPP_CONNECTION.CONTROLS.UNTIL')"
            />
          </div>
          <p
            v-if="errors.hours"
            class="m-0 text-sm text-n-ruby-11"
            role="alert"
          >
            {{ errors.hours }}
          </p>
        </div>
      </div>
    </div>

    <div>
      <NextButton
        type="submit"
        :label="t('WHATSAPP_CONNECTION.CONTROLS.SAVE')"
        :is-loading="isSaving"
        :disabled="isSaving || hasErrors"
      />
    </div>
  </form>
</template>
