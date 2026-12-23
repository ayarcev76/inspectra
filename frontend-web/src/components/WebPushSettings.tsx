import { useCallback, useEffect, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  Chip,
  CircularProgress,
  Stack,
  Typography,
} from '@mui/material';
import { NotificationsActive as NotificationsActiveIcon } from '@mui/icons-material';
import {
  disableWebPush,
  enableWebPush,
  getWebPushState,
  isWebPushSupported,
  type WebPushState,
} from '@/push/webPush';
import { toastStore } from '@/stores/toastStore';

export default function WebPushSettings() {
  const [state, setState] = useState<WebPushState | null>(null);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);

  const load = useCallback(async () => {
    setLoading(true);
    try {
      if (!isWebPushSupported()) {
        setState({ supported: false, permission: 'unsupported', configured: false, subscribed: false });
        return;
      }
      const next = await getWebPushState();
      setState(next);
    } catch {
      setState({
        supported: isWebPushSupported(),
        permission: isWebPushSupported() ? Notification.permission : 'unsupported',
        configured: false,
        subscribed: false,
      });
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void load();
  }, [load]);

  const handleToggle = async () => {
    if (!state) return;
    setBusy(true);
    try {
      if (state.subscribed) {
        await disableWebPush();
        toastStore.getState().addToast({ message: 'Push-уведомления отключены', type: 'success' });
      } else {
        await enableWebPush();
        toastStore.getState().addToast({ message: 'Push-уведомления включены', type: 'success' });
      }
      await load();
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка настройки push-уведомлений';
      toastStore.getState().addToast({ message, type: 'error' });
    } finally {
      setBusy(false);
    }
  };

  if (loading) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', p: 2 }}>
        <CircularProgress size={24} />
      </Box>
    );
  }

  if (!state) return null;

  const permissionDenied = state.permission === 'denied';

  return (
    <Box sx={{ maxWidth: 560 }}>
      <Stack direction="row" spacing={1} alignItems="center" sx={{ mb: 2 }}>
        <NotificationsActiveIcon color="primary" />
        <Typography variant="subtitle1" sx={{ fontWeight: 700 }}>
          Push-уведомления в браузере
        </Typography>
      </Stack>

      <Typography variant="body2" color="text.secondary" sx={{ mb: 2 }}>
        Уведомления приходят в браузер, даже если вкладка Inspectra закрыта. События и
        получатели настраиваются администратором в разделе «Настройки → Уведомления».
      </Typography>

      {!state.supported && (
        <Alert severity="warning" sx={{ mb: 2 }}>
          Браузер не поддерживает Web Push (требуется HTTPS или localhost и современный браузер).
        </Alert>
      )}
      {state.supported && !state.configured && (
        <Alert severity="info" sx={{ mb: 2 }}>
          Web Push не настроен на сервере: задайте VAPID_PUBLIC_KEY и VAPID_PRIVATE_KEY в окружении
          backend.
        </Alert>
      )}
      {permissionDenied && (
        <Alert severity="warning" sx={{ mb: 2 }}>
          Уведомления для сайта запрещены в настройках браузера. Разрешите их в настройках сайта и
          попробуйте снова.
        </Alert>
      )}

      <Stack direction="row" spacing={1} alignItems="center" sx={{ mb: 2, flexWrap: 'wrap' }}>
        <Chip
          label={state.subscribed ? 'Подключено на этом устройстве' : 'Не подключено'}
          color={state.subscribed ? 'success' : 'default'}
          size="small"
        />
        {state.supported && (
          <Chip
            label={
              state.permission === 'granted'
                ? 'Разрешение выдано'
                : state.permission === 'denied'
                  ? 'Разрешение запрещено'
                  : 'Разрешение не запрошено'
            }
            variant="outlined"
            size="small"
          />
        )}
      </Stack>

      <Button
        variant={state.subscribed ? 'outlined' : 'contained'}
        onClick={() => void handleToggle()}
        disabled={busy || !state.supported || !state.configured || permissionDenied}
        startIcon={busy ? <CircularProgress size={18} /> : <NotificationsActiveIcon />}
      >
        {state.subscribed ? 'Отключить push-уведомления' : 'Включить push-уведомления'}
      </Button>
    </Box>
  );
}
