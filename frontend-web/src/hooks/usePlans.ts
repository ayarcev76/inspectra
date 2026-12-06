import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { getPlans, createPlan, deletePlan, getAssignments, createAssignment, updateAssignment, deleteAssignment } from '@/api/plans';
import type { MonthlyPlanCreate, AssignmentCreate, AssignmentUpdate } from '@/api/plans';

// ===== Plans =====

const plansKeys = {
  all: ['plans'] as const,
  lists: () => [...plansKeys.all, 'list'] as const,
  detail: (id: string) => [...plansKeys.all, 'detail', id] as const,
};

export function usePlans(filters?: { year?: number; month?: number }) {
  return useQuery({
    queryKey: plansKeys.lists(),
    queryFn: () => getPlans(filters?.year, filters?.month),
  });
}

export function useCreatePlan() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (data: MonthlyPlanCreate) => createPlan(data),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: plansKeys.all });
    },
  });
}

export function useDeletePlan() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (id: string) => deletePlan(id),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: plansKeys.all });
    },
  });
}

// ===== Assignments =====

const assignmentsKeys = {
  all: ['assignments'] as const,
  lists: () => [...assignmentsKeys.all, 'list'] as const,
};

export function useAssignments(filters?: { month?: number; year?: number; inspector_id?: string }) {
  return useQuery({
    queryKey: assignmentsKeys.lists(),
    queryFn: () => getAssignments(filters),
  });
}

export function useCreateAssignment() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (data: AssignmentCreate) => createAssignment(data),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: assignmentsKeys.all });
    },
  });
}

export function useUpdateAssignment() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ id, data }: { id: string; data: AssignmentUpdate }) => updateAssignment(id, data),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: assignmentsKeys.all });
    },
  });
}

export function useDeleteAssignment() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (id: string) => deleteAssignment(id),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: assignmentsKeys.all });
    },
  });
}
