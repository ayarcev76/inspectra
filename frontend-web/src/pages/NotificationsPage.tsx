import { useCallback, useEffect, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  Chip,
  CircularProgress,
  Divider,
  FormControl,
  FormControlLabel,
  InputLabel,
  MenuItem,
  Paper,
  Select,
  Stack,
  Switch,
  Typography,
} from '@mui/material';
import {
  Add as AddIcon,
  Notifications as NotificationsIcon,
  Save as SaveIcon,
} from '@mui/icons-material';
import PageHeader from '@/components/PageHeader';
import { toastStore } from '@/stores/toastStore';
import {
  getNotificationSettings,
  updateNotificationSetting,
  type NotificationEventSetting,
  type NotificationRecipient,
  type NotificationSettingsResponse,
} from '@/api/notifications';

function scopeLabel(scope: string): string {
  return scope === 'inspection' ? 'События инспекций' : 'Общие события';
}

export default function NotificationsPage() {
  const [data, setData] = useState<NotificationSettingsResponse | null>(null);
  const [events, setEvents] = useState<NotificationEventSetting[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [savingKey, setSavingKey] = useState<string | null>(null);
  const [userPick, setUserPick] = useState<Record<string, string>>({});

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const response = await getNotificationSettings();
      // Получатели-email больше не настраиваются через интерфейс.
      const normalizedEvents = response.events.map((ev) => ({
        ...ev,
        recipients: ev.recipients.filter((r) => r.recipient_type !== 'email'),
      }));
      setData({ ...response, events: normalizedEvents });
      setEvents(normalizedEvents);
      setUserPick({});
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка загрузки настроек уведомлений';
      setError(message);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void load();
  }, [load]);

  const updateEvent = (key: string, patch: Partial<NotificationEventSetting>) => {
    setEvents((prev) => prev.map((ev) => (ev.key === key ? { ...ev, ...patch } : ev)));
  };

  const hasRecipient = (
    recipients: NotificationRecipient[],
    predicate: (r: NotificationRecipient) => boolean
  ) => recipients.some(predicate);

  const toggleRole = (event: NotificationEventSetting, role: string) => {
    const exists = hasRecipient(
      event.recipients,
      (r) => r.recipient_type === 'role' && r.role === role
    );
    const recipients = exists
      ? event.recipients.filter((r) => !(r.recipient_type === 'role' && r.role === role))
      : [...event.recipients, { recipient_type: 'role' as const, role }];
    updateEvent(event.key, { recipients });
  };

  const addSelectedUser = (event: NotificationEventSetting) => {
    const userId = userPick[event.key];
    if (!userId) {
      toastStore.getState().addToast({ message: 'Выберите пользователя', type: 'warning' });
      return;
    }
    const exists = event.recipients.some(
      (r) => r.recipient_type === 'user' && r.user_id === userId
    );
    if (!exists) {
      updateEvent(event.key, {
        recipients: [...event.recipients, { recipient_type: 'user' as const, user_id: userId }],
      });
    }
    setUserPick((prev) => ({ ...prev, [event.key]: '' }));
  };

  const removeUser = (event: NotificationEventSetting, userId: string) => {
    updateEvent(event.key, {
      recipients: event.recipients.filter(
        (r) => !(r.recipient_type === 'user' && r.user_id === userId)
      ),
    });
  };

  const handleSave = async (event: NotificationEventSetting) => {
    setSavingKey(event.key);
    try {
      const updated = await updateNotificationSetting(event.key, {
        is_enabled: event.is_enabled,
        email_enabled: event.email_enabled,
        push_enabled: event.push_enabled,
        recipients: event.recipients
          .filter((r) => r.recipient_type !== 'email')
          .map((r) => ({
            recipient_type: r.recipient_type,
            role: r.recipient_type === 'role' ? r.role ?? null : null,
            user_id: r.recipient_type === 'user' ? r.user_id ?? null : null,
            email: null,
          })),
      });
      setEvents((prev) => prev.map((ev) => (ev.key === event.key ? updated : ev)));
      toastStore.getState().addToast({ message: `Сохранено: ${event.title}`, type: 'success' });
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка сохранения настроек уведомлений';
      toastStore.getState().addToast({ message, type: 'error' });
    } finally {
      setSavingKey(null);
    }
  };

  if (loading) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', p: 4 }}>
        <CircularProgress />
      </Box>
    );
  }

  if (error) {
    return (
      <Box>
        <Alert severity="error">{error}</Alert>
        <Button sx={{ mt: 2 }} onClick={() => void load()}>
          Повторить
        </Button>
      </Box>
    );
  }

  return (
    <Box>
      <PageHeader
        icon={<NotificationsIcon sx={{ fontSize: 32 }} />}
        title="Настройки уведомлений"
        subtitle="Включение событий, выбор каналов и получателей уведомлений."
      />

      {data && (!data.delivery.smtp_configured || !data.delivery.notifications_enabled) && (
        <Alert severity="warning" sx={{ mb: 2 }}>
          Отправка писем сейчас отключена: задайте SMTP_* и NOTIFICATIONS_ENABLED=true в окружении
          backend. Настройки событий и получателей при этом сохраняются.
        </Alert>
      )}
      {data && (!data.delivery.web_push_configured || !data.delivery.mobile_push_configured) && (
        <Alert severity="info" sx={{ mb: 2 }}>
          Push-канал: Web Push {data.delivery.web_push_configured ? 'настроен' : 'не настроен (VAPID)'},
          мобильный FCM {data.delivery.mobile_push_configured ? 'настроен' : 'не настроен (сервисный аккаунт)'}.
          Настройки событий сохраняются независимо от готовности провайдеров.
        </Alert>
      )}

      <Stack spacing={2}>
        {events.map((event) => {
          const selectedUserIds = event.recipients
            .filter((r) => r.recipient_type === 'user' && r.user_id)
            .map((r) => r.user_id as string);
          const usersById = new Map((data?.users || []).map((u) => [u.id, u]));
          const availableUsers = (data?.users || []).filter(
            (u) => !selectedUserIds.includes(u.id)
          );

          return (
            <Paper
              key={event.key}
              elevation={0}
              sx={{
                p: 2.5,
                borderRadius: 3,
                border: '1px solid #e2e8f0',
                boxShadow: '0 2px 20px rgba(0,0,0,0.06)',
              }}
            >
              <Box sx={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', gap: 2 }}>
                <Box>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 0.5, flexWrap: 'wrap' }}>
                    <Typography variant="subtitle1" sx={{ fontWeight: 700 }}>
                      {event.title}
                    </Typography>
                    <Chip label={scopeLabel(event.scope)} size="small" variant="outlined" />
                  </Box>
                  <Typography variant="body2" color="text.secondary">
                    {event.description}
                  </Typography>
                </Box>
                <FormControlLabel
                  control={
                    <Switch
                      checked={event.is_enabled}
                      onChange={(e) => updateEvent(event.key, { is_enabled: e.target.checked })}
                    />
                  }
                  label={event.is_enabled ? 'Включено' : 'Выключено'}
                  sx={{ m: 0, whiteSpace: 'nowrap' }}
                />
              </Box>

              <Box sx={{ display: 'flex', gap: 2, flexWrap: 'wrap', mt: 1.5 }}>
                <FormControlLabel
                  control={
                    <Switch
                      size="small"
                      checked={event.email_enabled}
                      disabled={!event.is_enabled}
                      onChange={(e) => updateEvent(event.key, { email_enabled: e.target.checked })}
                    />
                  }
                  label="Email"
                />
                <FormControlLabel
                  control={
                    <Switch
                      size="small"
                      checked={event.push_enabled}
                      disabled={!event.is_enabled}
                      onChange={(e) => updateEvent(event.key, { push_enabled: e.target.checked })}
                    />
                  }
                  label="Push"
                />
              </Box>

              <Divider sx={{ my: 1.5 }} />

              <Typography variant="body2" sx={{ fontWeight: 600, mb: 1 }}>
                Получатели
              </Typography>

              <Box sx={{ mb: 1.5 }}>
                <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mb: 0.75 }}>
                  По ролям (руководители и подрядчики получат только события в своей зоне видимости)
                </Typography>
                <Box sx={{ display: 'flex', gap: 0.75, flexWrap: 'wrap' }}>
                  {(data?.roles || []).map((role) => {
                    const selected = hasRecipient(
                      event.recipients,
                      (r) => r.recipient_type === 'role' && r.role === role.value
                    );
                    return (
                      <Chip
                        key={role.value}
                        label={role.label}
                        clickable
                        color={selected ? 'primary' : 'default'}
                        variant={selected ? 'filled' : 'outlined'}
                        onClick={() => toggleRole(event, role.value)}
                      />
                    );
                  })}
                </Box>
              </Box>

              <Box sx={{ mb: 1.5 }}>
                <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mb: 0.75 }}>
                  Конкретные пользователи
                </Typography>
                <Box sx={{ display: 'flex', gap: 1, flexWrap: 'wrap', alignItems: 'center' }}>
                  <FormControl size="small" sx={{ minWidth: 320, flex: '1 1 320px' }}>
                    <InputLabel id={`users-${event.key}`}>Выберите пользователя</InputLabel>
                    <Select
                      labelId={`users-${event.key}`}
                      label="Выберите пользователя"
                      value={userPick[event.key] || ''}
                      onChange={(e) =>
                        setUserPick((prev) => ({ ...prev, [event.key]: e.target.value }))
                      }
                    >
                      {availableUsers.map((u) => (
                        <MenuItem key={u.id} value={u.id}>
                          {u.full_name} — {u.email}
                        </MenuItem>
                      ))}
                    </Select>
                  </FormControl>
                  <Button
                    variant="outlined"
                    startIcon={<AddIcon />}
                    disabled={!userPick[event.key]}
                    onClick={() => addSelectedUser(event)}
                  >
                    Добавить
                  </Button>
                </Box>

                {selectedUserIds.length > 0 && (
                  <Box sx={{ display: 'flex', gap: 0.75, flexWrap: 'wrap', mt: 1 }}>
                    {selectedUserIds.map((userId) => {
                      const user = usersById.get(userId);
                      return (
                        <Chip
                          key={`${event.key}-${userId}`}
                          label={user ? `${user.full_name} — ${user.email}` : userId}
                          onDelete={() => removeUser(event, userId)}
                        />
                      );
                    })}
                  </Box>
                )}
              </Box>

              {event.recipients.some((r) => r.recipient_type === 'role') && (
                <Box sx={{ mb: 1.5 }}>
                  <Typography variant="caption" color="text.secondary">
                    Выбранные роли:{' '}
                    {event.recipients
                      .filter((r) => r.recipient_type === 'role')
                      .map((r) => (data?.roles || []).find((x) => x.value === r.role)?.label || r.role)
                      .join(', ')}
                  </Typography>
                </Box>
              )}

              <Box sx={{ display: 'flex', justifyContent: 'flex-end' }}>
                <Button
                  variant="contained"
                  startIcon={savingKey === event.key ? <CircularProgress size={18} /> : <SaveIcon />}
                  disabled={savingKey === event.key}
                  onClick={() => void handleSave(event)}
                >
                  Сохранить событие
                </Button>
              </Box>
            </Paper>
          );
        })}
      </Stack>
    </Box>
  );
}
