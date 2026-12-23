import api from './client';

export interface InboxNotification {
  id: string;
  event_key: string;
  title: string;
  body: string;
  data: Record<string, unknown>;
  is_read: boolean;
  read_at: string | null;
  created_at: string | null;
}

export interface InboxEventType {
  key: string;
  label: string;
  count: number;
}

export interface InboxResponse {
  items: InboxNotification[];
  unread_count: number;
  total: number;
  event_types: InboxEventType[];
}

export async function getInbox(params?: {
  limit?: number;
  offset?: number;
  unread_only?: boolean;
  event_key?: string;
}) {
  const response = await api.get<InboxResponse>('/notifications/inbox', { params });
  return response.data;
}

export async function getUnreadCount() {
  const response = await api.get<{ unread_count: number }>(
    '/notifications/inbox/unread-count'
  );
  return response.data.unread_count;
}

export async function markNotificationRead(id: string) {
  const response = await api.post(`/notifications/inbox/${id}/read`);
  return response.data;
}

export async function markAllNotificationsRead() {
  const response = await api.post<{ updated: number }>('/notifications/inbox/read-all');
  return response.data;
}

export async function deleteInboxNotification(id: string) {
  await api.delete(`/notifications/inbox/${id}`);
}
