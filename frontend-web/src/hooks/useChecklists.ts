import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { getChecklists, createChecklist, updateChecklist, deleteChecklist } from '@/api/checklists';
import { getEnterprises, getDepartments } from '@/api/platforms';
import type { Checklist, ChecklistCreate } from '@/types/checklist';
import type { Enterprise, SubDepartment } from '@/types/platform';

// Keys
const checklistsKeys = {
  all: ['checklists'] as const,
  lists: () => [...checklistsKeys.all, 'list'] as const,
  details: () => [...checklistsKeys.all, 'detail'] as const,
  detail: (id: string) => [...checklistsKeys.details(), id] as const,
};

const platformsKeys = {
  all: ['platforms'] as const,
  enterprises: () => [...platformsKeys.all, 'enterprises'] as const,
  departments: () => [...platformsKeys.all, 'departments'] as const,
};

// Checklists queries
export function useChecklists(is_active?: boolean) {
  return useQuery({
    queryKey: checklistsKeys.lists(),
    queryFn: () => getChecklists({ limit: 100, is_active: is_active ?? true }),
  });
}

// Platforms queries
export function useEnterprises() {
  return useQuery({
    queryKey: platformsKeys.enterprises(),
    queryFn: () => getEnterprises(true),
  });
}

export function useDepartments(enterprise_id?: string) {
  return useQuery({
    queryKey: platformsKeys.departments(),
    queryFn: () => getDepartments({ active_only: true }),
    enabled: !!enterprise_id,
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
