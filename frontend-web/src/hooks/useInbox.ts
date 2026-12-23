import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  deleteInboxNotification,
  getInbox,
  getUnreadCount,
  markAllNotificationsRead,
  markNotificationRead,
} from '@/api/inbox';

export const inboxKeys = {
  all: ['inbox'] as const,
  unread: ['inbox', 'unread'] as const,
  list: (unreadOnly: boolean, eventKey?: string) =>
    ['inbox', 'list', unreadOnly, eventKey ?? 'all'] as const,
};

export function useUnreadCount() {
  return useQuery({
    queryKey: inboxKeys.unread,
    queryFn: getUnreadCount,
    refetchInterval: 30000,
    refetchOnWindowFocus: true,
    staleTime: 10000,
  });
}

export function useInboxList(unreadOnly: boolean, eventKey?: string) {
  return useQuery({
    queryKey: inboxKeys.list(unreadOnly, eventKey),
    queryFn: () =>
      getInbox({ limit: 100, unread_only: unreadOnly, event_key: eventKey }),
    refetchOnWindowFocus: true,
  });
}

export function useDeleteNotification() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: deleteInboxNotification,
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: inboxKeys.all });
    },
  });
}

export function useMarkNotificationRead() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: markNotificationRead,
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: inboxKeys.all });
    },
  });
}

export function useMarkAllNotificationsRead() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: markAllNotificationsRead,
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: inboxKeys.all });
    },
  });
}
