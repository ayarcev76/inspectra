import { useQuery } from '@tanstack/react-query';
import { getDashboardSummary } from '@/api/reports';
import type { Inspection } from '@/types/inspection';
import type { ContractorRating } from '@/api/reports';

export interface DashboardStats {
  totalInspections: number;
  inProgress: number;
  completed: number;
  violations: number;
  complianceScore: number;
  statusCounts: Record<string, number>;
  contractorRatings: ContractorRating[];
  recentInspections: Inspection[];
}

export function useDashboard() {
  return useQuery({
    queryKey: ['dashboard'],
    queryFn: async () => {
      const summary = await getDashboardSummary();
      const byStatus = summary.inspections_by_status ?? {};

      return {
        totalInspections: summary.total_inspections ?? 0,
        inProgress: byStatus.in_progress ?? 0,
        completed: (byStatus.completed ?? 0) + (byStatus.submitted ?? 0),
        violations: summary.violations_count ?? 0,
        complianceScore: Math.round(summary.avg_score ?? 0),
        statusCounts: byStatus,
        contractorRatings: summary.contractor_ratings ?? [],
        recentInspections: (summary.recent_inspections ?? []).slice(0, 5) as unknown as Inspection[],
      };
    },
  });
}
