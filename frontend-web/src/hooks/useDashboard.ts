import { useQuery } from '@tanstack/react-query';
import { getInspections } from '@/api/inspections';
import type { Inspection } from '@/types/inspection';

export interface DashboardStats {
  totalInspections: number;
  inProgress: number;
  completed: number;
  violations: number;
  complianceScore: number;
  recentInspections: Inspection[];
}

const defaultStats: DashboardStats = {
  totalInspections: 0,
  inProgress: 0,
  completed: 0,
  violations: 0,
  complianceScore: 0,
  recentInspections: [],
};

export function useDashboard() {
  return useQuery({
    queryKey: ['dashboard'],
    queryFn: async () => {
      const response = await getInspections({ limit: 100 });
      const inspections = Array.isArray(response) ? response : response.items || [];

      const total = inspections.length;
      const inProgress = inspections.filter((i) => i.status === 'in_progress').length;
      const completed = inspections.filter(
        (i) => i.status === 'completed' || i.status === 'submitted'
      ).length;

      const violations = (inspections as any[]).reduce(
        (sum, insp) => sum + ((insp as any).violations_count || 0),
        0
      );

      const scored = inspections.filter((i) => (i as any).score != null);
      const avgScore =
        scored.length > 0
          ? Math.round(
              scored.reduce((sum, i) => sum + ((i as any).score || 0), 0) / scored.length
            )
          : 0;

      return {
        totalInspections: total,
        inProgress,
        completed,
        violations,
        complianceScore: avgScore,
        recentInspections: inspections.slice(0, 5),
      };
    },
    staleTime: 5 * 60 * 1000,
  });
}
