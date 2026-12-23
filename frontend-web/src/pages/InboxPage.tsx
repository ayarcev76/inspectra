import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  Alert,
  Box,
  Button,
  Chip,
  CircularProgress,
  Divider,
  FormControl,
  IconButton,
  InputLabel,
  MenuItem,
  Paper,
  Select,
  Tab,
  Tabs,
  Typography,
} from '@mui/material';
import {
  DeleteOutline as DeleteOutlineIcon,
  DoneAll as DoneAllIcon,
  Notifications as NotificationsIcon,
} from '@mui/icons-material';
import PageHeader from '@/components/PageHeader';
import { toastStore } from '@/stores/toastStore';
import type { InboxNotification } from '@/api/inbox';
import {
  useDeleteNotification,
  useInboxList,
  useMarkAllNotificationsRead,
  useMarkNotificationRead,
} from '@/hooks/useInbox';

function formatDateTime(value: string | null): string {
  if (!value) return '';
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return '';
  return date.toLocaleString('ru-RU', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

function notificationUrl(notification: InboxNotification): string | null {
  const data = notification.data || {};
  if (typeof data.url === 'string' && data.url) return data.url;
  if (typeof data.inspection_id === 'string' && data.inspection_id) {
    return `/inspections/${data.inspection_id}`;
  }
  return null;
}

export default function InboxPage() {
  const navigate = useNavigate();
  const [unreadOnly, setUnreadOnly] = useState(false);
  const [eventFilter, setEventFilter] = useState<string>('all');
  const [deletingId, setDeletingId] = useState<string | null>(null);
  const { data, isLoading, error, refetch } = useInboxList(
    unreadOnly,
    eventFilter === 'all' ? undefined : eventFilter
  );
  const markRead = useMarkNotificationRead();
  const markAll = useMarkAllNotificationsRead();
  const deleteNotification = useDeleteNotification();

  const items = data?.items || [];
  const unreadCount = data?.unread_count || 0;
  const eventTypes = data?.event_types || [];

  useEffect(() => {
    if (
      eventFilter !== 'all' &&
      data &&
      !data.event_types.some((type) => type.key === eventFilter)
    ) {
      setEventFilter('all');
    }
  }, [data, eventFilter]);

  const handleOpen = async (notification: InboxNotification) => {
    if (!notification.is_read) {
      try {
        await markRead.mutateAsync(notification.id);
      } catch {
        // Открытие уведомления не должно блокироваться ошибкой отметки.
      }
    }
    const url = notificationUrl(notification);
    if (url) navigate(url);
  };

  const handleMarkAll = async () => {
    try {
      const result = await markAll.mutateAsync();
      toastStore.getState().addToast({
        message: result.updated > 0 ? 'Все уведомления прочитаны' : 'Непрочитанных нет',
        type: 'success',
      });
    } catch {
      toastStore.getState().addToast({ message: 'Ошибка обновления уведомлений', type: 'error' });
    }
  };

  const handleDelete = async (notificationId: string) => {
    setDeletingId(notificationId);
    try {
      await deleteNotification.mutateAsync(notificationId);
      toastStore.getState().addToast({ message: 'Уведомление удалено', type: 'success' });
    } catch {
      toastStore.getState().addToast({ message: 'Не удалось удалить уведомление', type: 'error' });
    } finally {
      setDeletingId(null);
    }
  };

  return (
    <Box>
      <PageHeader
        icon={<NotificationsIcon sx={{ fontSize: 32 }} />}
        title="Уведомления"
        subtitle="События, которые к вам поступили."
        action={
          <Button
            variant="contained"
            startIcon={markAll.isPending ? <CircularProgress size={18} /> : <DoneAllIcon />}
            disabled={unreadCount === 0 || markAll.isPending}
            onClick={() => void handleMarkAll()}
            sx={{
              background: 'linear-gradient(135deg, rgba(255,255,255,0.25) 0%, rgba(255,255,255,0.05) 100%)',
              color: '#fff',
              border: '1px solid rgba(255,255,255,0.5)',
              '&:hover': { bgcolor: 'rgba(255,255,255,0.15)' },
            }}
          >
            Прочитать все
          </Button>
        }
      />

      <Paper
        elevation={0}
        sx={{
          borderRadius: 3,
          border: '1px solid #e2e8f0',
          overflow: 'hidden',
          boxShadow: '0 2px 20px rgba(0,0,0,0.06)',
        }}
      >
        <Tabs
          value={unreadOnly ? 1 : 0}
          onChange={(_, value) => setUnreadOnly(value === 1)}
          sx={{ px: 1, borderBottom: '1px solid #e2e8f0' }}
        >
          <Tab label="Все" />
          <Tab label={`Непрочитанные${unreadCount > 0 ? ` (${unreadCount})` : ''}`} />
        </Tabs>

        <Box sx={{ px: 2, py: 1.5, borderBottom: '1px solid #e2e8f0', display: 'flex', alignItems: 'center', gap: 1.5 }}>
          <FormControl size="small" sx={{ minWidth: 260 }}>
            <InputLabel id="inbox-event-filter-label">Тип события</InputLabel>
            <Select
              labelId="inbox-event-filter-label"
              label="Тип события"
              value={eventFilter}
              onChange={(e) => setEventFilter(e.target.value)}
            >
              <MenuItem value="all">Все типы</MenuItem>
              {eventTypes.map((type) => (
                <MenuItem key={type.key} value={type.key}>
                  {type.label} ({type.count})
                </MenuItem>
              ))}
            </Select>
          </FormControl>
        </Box>

        {isLoading && (
          <Box sx={{ display: 'flex', justifyContent: 'center', p: 4 }}>
            <CircularProgress />
          </Box>
        )}

        {!isLoading && error && (
          <Box sx={{ p: 2 }}>
            <Alert
              severity="error"
              action={
                <Button color="inherit" size="small" onClick={() => void refetch()}>
                  Повторить
                </Button>
              }
            >
              Не удалось загрузить уведомления
            </Alert>
          </Box>
        )}

        {!isLoading && !error && items.length === 0 && (
          <Box sx={{ p: 4, textAlign: 'center' }}>
            <NotificationsIcon sx={{ fontSize: 48, color: 'text.disabled', mb: 1 }} />
            <Typography color="text.secondary">
              {eventFilter !== 'all'
                ? 'Уведомлений выбранного типа нет'
                : unreadOnly
                  ? 'Непрочитанных уведомлений нет'
                  : 'Уведомлений пока нет'}
            </Typography>
          </Box>
        )}

        {!isLoading &&
          !error &&
          items.map((notification, index) => (
            <Box key={notification.id}>
              {index > 0 && <Divider />}
              <Box
                onClick={() => void handleOpen(notification)}
                sx={{
                  px: 2.5,
                  py: 2,
                  cursor: notificationUrl(notification) ? 'pointer' : 'default',
                  backgroundColor: notification.is_read ? 'transparent' : 'rgba(21, 101, 192, 0.04)',
                  transition: 'background-color 0.15s',
                  '&:hover': { backgroundColor: 'rgba(15, 23, 42, 0.04)' },
                }}
              >
                <Box sx={{ display: 'flex', justifyContent: 'space-between', gap: 2, alignItems: 'flex-start' }}>
                  <Box sx={{ minWidth: 0 }}>
                    <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, flexWrap: 'wrap' }}>
                      <Typography
                        variant="subtitle2"
                        sx={{ fontWeight: notification.is_read ? 500 : 700 }}
                      >
                        {notification.title}
                      </Typography>
                      {!notification.is_read && (
                        <Chip label="Новое" size="small" color="primary" />
                      )}
                    </Box>
                    {notification.body && (
                      <Typography variant="body2" color="text.secondary" sx={{ mt: 0.5 }}>
                        {notification.body}
                      </Typography>
                    )}
                  </Box>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                    <Typography variant="caption" color="text.secondary" sx={{ whiteSpace: 'nowrap' }}>
                      {formatDateTime(notification.created_at)}
                    </Typography>
                    <IconButton
                      size="small"
                      aria-label="Удалить уведомление"
                      disabled={deletingId === notification.id}
                      onClick={(e) => {
                        e.stopPropagation();
                        void handleDelete(notification.id);
                      }}
                      sx={{
                        color: 'text.secondary',
                        '&:hover': { color: 'error.main' },
                      }}
                    >
                      {deletingId === notification.id ? (
                        <CircularProgress size={16} />
                      ) : (
                        <DeleteOutlineIcon fontSize="small" />
                      )}
                    </IconButton>
                  </Box>
                </Box>
              </Box>
            </Box>
          ))}
      </Paper>
    </Box>
  );
}
