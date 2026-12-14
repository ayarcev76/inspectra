import api from './client';

export interface DashboardSummary {
  inspections_by_status: Record<string, number>;
  total_inspections: number;
  violations_count: number;
  avg_score: number;
  recent_inspections: Array<{
    id: string;
    status: string;
    created_at: string;
    inspection_no: string | null;
    score: number | null;
    enterprise_id: string;
  }>;
}

/** Сводка дашборда: агрегаты общие, recent_inspections — в пределах scope. */
export async function getDashboardSummary(): Promise<DashboardSummary> {
  const response = await api.get<DashboardSummary>('/reports/dashboard/summary');
  return response.data;
}
