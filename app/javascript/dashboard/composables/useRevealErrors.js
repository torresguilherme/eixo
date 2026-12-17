import { reactive, ref } from 'vue';

// Form errors appear once the person has left the field or tried to submit,
// never on a form they have only just opened.
export function useRevealErrors() {
  const touched = reactive({});
  const attempted = ref(false);

  const touch = field => {
    touched[field] = true;
  };
  const reveal = (field, error) =>
    attempted.value || touched[field] ? error : '';
  const attempt = () => {
    attempted.value = true;
  };
  const reset = () => {
    attempted.value = false;
    Object.keys(touched).forEach(field => delete touched[field]);
  };

  return { touch, reveal, attempt, reset };
}
