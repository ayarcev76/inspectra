import api from './client';

export type NotificationRecipientType = 'role' | 'user' | 'email';

export interface NotificationRecipient {
  id?: string;
  recipient_type: NotificationRecipientType;
  role?: string | null;
  user_id?: string | null;
  user_name?: string | null;
  user_email?: string | null;
  email?: string | null;
}

export interface NotificationEventSetting {
  key: string;
  title: string;
  description: string;
  scope: 'global' | 'inspection';
  is_enabled: boolean;
  email_enabled: boolean;
  push_enabled: boolean;
  recipients: NotificationRecipient[];
}

export interface NotificationSettingsResponse {
  events: NotificationEventSetting[];
  roles: { value: string; label: string }[];
  users: { id: string; full_name: string; email: string; roles: string[] }[];
  delivery: {
    notifications_enabled: boolean;
    smtp_configured: boolean;
    web_push_configured: boolean;
    mobile_push_configured: boolean;
  };
}

export interface NotificationSettingPayload {
  is_enabled: boolean;
  email_enabled: boolean;
  push_enabled: boolean;
  recipients: {
    recipient_type: NotificationRecipientType;
    role?: string | null;
    user_id?: string | null;
    email?: string | null;
  }[];
}

export async function getNotificationSettings() {
  const response = await api.get<NotificationSettingsResponse>('/notifications/settings');
  return response.data;
}

export async function updateNotificationSetting(
  eventKey: string,
  data: NotificationSettingPayload
) {
  const response = await api.put<NotificationEventSetting>(
    `/notifications/settings/${eventKey}`,
    data
  );
  return response.data;
}
