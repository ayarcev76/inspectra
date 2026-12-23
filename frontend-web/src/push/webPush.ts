import {
  getWebPushConfig,
  subscribeWebPush,
  unsubscribeWebPush,
  type WebPushSubscribePayload,
} from '@/api/push';

export interface WebPushState {
  supported: boolean;
  permission: NotificationPermission | 'unsupported';
  configured: boolean;
  subscribed: boolean;
}

export function isWebPushSupported(): boolean {
  return (
    typeof window !== 'undefined' &&
    'serviceWorker' in navigator &&
    'PushManager' in window &&
    'Notification' in window
  );
}

function urlBase64ToUint8Array(base64String: string): Uint8Array {
  const padding = '='.repeat((4 - (base64String.length % 4)) % 4);
  const base64 = (base64String + padding).replace(/-/g, '+').replace(/_/g, '/');
  const rawData = window.atob(base64);
  const outputArray = new Uint8Array(rawData.length);
  for (let i = 0; i < rawData.length; i += 1) {
    outputArray[i] = rawData.charCodeAt(i);
  }
  return outputArray;
}

async function registerServiceWorker(): Promise<ServiceWorkerRegistration> {
  const registration = await navigator.serviceWorker.register('/sw.js', { scope: '/' });
  await navigator.serviceWorker.ready;
  return registration;
}

async function getCurrentSubscription(): Promise<PushSubscription | null> {
  if (!isWebPushSupported()) return null;
  const registration = await navigator.serviceWorker.getRegistration('/');
  if (!registration) return null;
  return registration.pushManager.getSubscription();
}

function subscriptionToPayload(subscription: PushSubscription): WebPushSubscribePayload {
  const json = subscription.toJSON();
  const keys = json.keys || {};
  if (!json.endpoint || !keys.p256dh || !keys.auth) {
    throw new Error('Не удалось получить ключи push-подписки браузера');
  }
  return {
    endpoint: json.endpoint,
    p256dh: keys.p256dh,
    auth: keys.auth,
    user_agent: navigator.userAgent,
  };
}

export async function getWebPushState(): Promise<WebPushState> {
  if (!isWebPushSupported()) {
    return { supported: false, permission: 'unsupported', configured: false, subscribed: false };
  }
  const config = await getWebPushConfig();
  const subscription = await getCurrentSubscription();
  return {
    supported: true,
    permission: Notification.permission,
    configured: config.enabled && Boolean(config.public_key),
    subscribed: Boolean(subscription),
  };
}

export async function enableWebPush(): Promise<void> {
  if (!isWebPushSupported()) {
    throw new Error('Браузер не поддерживает push-уведомления');
  }
  const config = await getWebPushConfig();
  if (!config.enabled || !config.public_key) {
    throw new Error('Push-уведомления не настроены на сервере (VAPID-ключи)');
  }
  const permission = await Notification.requestPermission();
  if (permission !== 'granted') {
    throw new Error('Разрешение на уведомления не выдано');
  }
  const registration = await registerServiceWorker();
  let subscription = await registration.pushManager.getSubscription();
  if (!subscription) {
    subscription = await registration.pushManager.subscribe({
      userVisibleOnly: true,
      applicationServerKey: urlBase64ToUint8Array(config.public_key) as BufferSource,
    });
  }
  await subscribeWebPush(subscriptionToPayload(subscription));
}

export async function disableWebPush(): Promise<void> {
  const subscription = await getCurrentSubscription();
  if (!subscription) return;
  const endpoint = subscription.endpoint;
  try {
    await unsubscribeWebPush(endpoint);
  } finally {
    await subscription.unsubscribe().catch(() => undefined);
  }
}

export async function syncWebPushIfGranted(): Promise<void> {
  if (!isWebPushSupported() || Notification.permission !== 'granted') return;
  try {
    const config = await getWebPushConfig();
    if (!config.enabled || !config.public_key) return;
    const registration = await registerServiceWorker();
    let subscription = await registration.pushManager.getSubscription();
    if (!subscription) {
      subscription = await registration.pushManager.subscribe({
        userVisibleOnly: true,
        applicationServerKey: urlBase64ToUint8Array(config.public_key) as BufferSource,
      });
    }
    await subscribeWebPush(subscriptionToPayload(subscription));
  } catch (err) {
    console.warn('Не удалось синхронизировать Web Push подписку', err);
  }
}
