import api from './client';

export interface ContractorRating {
  id: string;
  name: string;
  inspections_count: number;
  violations_count: number;
  rating: number;
}

export interface DashboardFilters {
  enterprise_id?: string;
  department_id?: string;
  date_from?: string;
  date_to?: string;
}

export interface DashboardSummary {
  inspections_by_status: Record<string, number>;
  total_inspections: number;
  violations_count: number;
  avg_score: number;
  contractor_ratings?: ContractorRating[];
  recent_inspections: Array<{
    id: string;
    status: string;
    created_at: string;
    inspection_no: string | null;
    score: number | null;
    enterprise_id: string;
  }>;
}

/** Сводка дашборда с фильтрами по предприятию, подразделению и периоду. */
export async function getDashboardSummary(
  filters?: DashboardFilters
): Promise<DashboardSummary> {
  const response = await api.get<DashboardSummary>('/reports/dashboard/summary', {
    params: filters,
  });
  return response.data;
}
