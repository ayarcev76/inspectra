import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { getInspections, getInspectionById, createInspection, updateInspection, deleteInspection, deleteAllInspections } from '@/api/inspections';
import type { InspectionCreate, InspectionStatus } from '@/types/inspection';
import { authStore } from '@/stores/authStore';

export function useIsAdmin(): boolean {
  const { user } = authStore();
  return user?.user_roles?.some(r => r.role === 'admin') ?? false;
}

export function useIsFullAdmin(): boolean {
  const { user } = authStore();
  if (!user) return false;
  const hasFullAdminRole = user.user_roles?.some(
    (r) => r.role === 'admin' && r.scope_level === 'admin'
  );
  if (hasFullAdminRole) return true;
  return (
    (user.roles?.includes('admin') ?? false) &&
    user.scope_level === 'admin' &&
    !(user.user_roles?.length)
  );
}

// Keys
const inspectionsKeys = {
  all: ['inspections'] as const,
  lists: () => [...inspectionsKeys.all, 'list'] as const,
  list: (filters?: { status?: InspectionStatus; search?: string }) =>
    [...inspectionsKeys.lists(), filters] as const,
  details: () => [...inspectionsKeys.all, 'detail'] as const,
  detail: (id: string) => [...inspectionsKeys.details(), id] as const,
};

// Queries
export function useInspections(filters?: { status?: InspectionStatus; search?: string }) {
  return useQuery({
    queryKey: inspectionsKeys.list(filters),
    queryFn: () => getInspections({ limit: 100, ...(filters?.status ? { status: filters.status } : {}) }),
    // Список инспекций должен быть актуальным при каждом переходе на страницу
    // (например, после завершения инспекции), даже если кэш ещё «свежий».
    refetchOnMount: 'always',
    refetchOnWindowFocus: true,
  });
}

export function useInspection(id: string | undefined) {
  return useQuery({
    queryKey: inspectionsKeys.detail(id || ''),
    queryFn: () => getInspectionById(id || ''),
    enabled: !!id,
  });
}

// Mutations
export function useDeleteInspection() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (id: string) => deleteInspection(id),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: inspectionsKeys.all });
    },
  });
}

export function useDeleteAllInspections() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: () => deleteAllInspections(),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: inspectionsKeys.all });
      queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    },
  });
}

export function useCreateInspection() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (data: InspectionCreate) => createInspection(data),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: inspectionsKeys.all });
    },
  });
}

export function useUpdateInspection() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: ({ id, data }: { id: string; data: Partial<InspectionCreate> }) => updateInspection(id, data),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: inspectionsKeys.all });
    },
  });
}
