import { Alert, Snackbar, Slide, SlideProps } from '@mui/material';
import { toastStore } from './toastStore';

function TransitionUp(props: SlideProps) {
  return <Slide {...props} direction="up" />;
}

export function ToastContainer() {
  const toasts = toastStore((s) => s.toasts);
  const removeToast = toastStore((s) => s.removeToast);

  return (
    <>
      {toasts.map((toast) => (
        <Snackbar
          key={toast.id}
          open={true}
          autoHideDuration={toast.duration ?? 4000}
          onClose={() => removeToast(toast.id)}
          anchorOrigin={{ vertical: 'bottom', horizontal: 'right' }}
          TransitionComponent={TransitionUp}
        >
          <Alert
            severity={toast.type}
            variant="filled"
            onClose={() => removeToast(toast.id)}
            sx={{ minWidth: 300 }}
          >
            {toast.message}
          </Alert>
        </Snackbar>
      ))}
    </>
  );
}
