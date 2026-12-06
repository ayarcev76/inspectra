import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { getChecklists, createChecklist, updateChecklist, deleteChecklist } from '@/api/checklists';
import type { Checklist, ChecklistCreate } from '@/types/checklist';

// Safety rules queries
export function useSafetyRules(is_active?: boolean) {
  return useQuery({
    queryKey: ['safety-rules', { is_active }],
    queryFn: async () => {
      const { getSafetyRules } = await import('@/api/checklists');
      const data = await getSafetyRules({ is_active: is_active ?? true });
      return data;
    },
  });
}

// Keys
const checklistsKeys = {
  all: ['checklists'] as const,
  lists: () => [...checklistsKeys.all, 'list'] as const,
  details: () => [...checklistsKeys.all, 'detail'] as const,
  detail: (id: string) => [...checklistsKeys.details(), id] as const,
};

// Checklists queries
export function useChecklists(is_active?: boolean) {
  return useQuery({
    queryKey: checklistsKeys.lists(),
    queryFn: () => getChecklists({ limit: 100, is_active: is_active ?? true }),
  });
}

// Mutations
export function useDeleteChecklist() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (id: string) => deleteChecklist(id),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: checklistsKeys.all });
    },
  });
}
