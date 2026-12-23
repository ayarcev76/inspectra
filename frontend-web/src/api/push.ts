import api from './client';

export interface WebPushConfig {
  enabled: boolean;
  public_key: string;
}

export interface PushStatus {
  web_subscriptions: number;
  mobile_tokens: number;
  web_push_configured: boolean;
  fcm_configured: boolean;
}

export interface WebPushSubscribePayload {
  endpoint: string;
  p256dh: string;
  auth: string;
  user_agent?: string;
}

export async function getWebPushConfig() {
  const response = await api.get<WebPushConfig>('/push/web/config');
  return response.data;
}

export async function getPushStatus() {
  const response = await api.get<PushStatus>('/push/status');
  return response.data;
}

export async function subscribeWebPush(payload: WebPushSubscribePayload) {
  const response = await api.post('/push/web/subscribe', payload);
  return response.data;
}

export async function unsubscribeWebPush(endpoint: string) {
  await api.delete('/push/web/subscribe', { data: { endpoint } });
}
