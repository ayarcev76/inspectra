import api from './client';

// Типы для заявки на регистрацию
export interface RegistrationRequest {
  id: string;
  full_name: string;
  email: string;
  manager_email: string | null;
  status: 'pending' | 'approved' | 'rejected';
  rejected_reason: string | null;
  approved_by_id: string | null;
  approved_at: string | null;
  created_at: string;
  updated_at: string;
}

export interface RegistrationRequestList {
  total: number;
  skip: number;
  limit: number;
  items: RegistrationRequest[];
}

export interface CreateRegistrationRequest {
  full_name: string;
  email: string;
  manager_email?: string;
  password: string;
  password_confirm: string;
}

export interface RejectRegistrationRequest {
  reason?: string;
}

// Создать заявку на регистрацию
export async function createRegistrationRequest(data: CreateRegistrationRequest) {
  const response = await api.post<CreateRegistrationRequestResponse>('/registration/request', data);
  return response.data;
}

export interface CreateRegistrationRequestResponse {
  message: string;
  request: RegistrationRequest;
}

// Получить список заявок (админ)
export async function getRegistrationRequests(status_filter?: string) {
  const params = status_filter ? { status_filter } : {};
  const response = await api.get<RegistrationRequestList>('/registration/requests', { params });
  return response.data;
}

// Получить заявку (админ)
export async function getRegistrationRequestById(id: string) {
  const response = await api.get<RegistrationRequest>(`/registration/requests/${id}`);
  return response.data;
}

// Одобрить заявку (админ) — автоматически авторизует нового пользователя
export async function approveRegistrationRequest(id: string) {
  const response = await api.patch<ApproveRegistrationRequestResponse>(`/registration/requests/${id}/approve`);
  return response.data;
}

export interface ApproveRegistrationRequestResponse {
  message: string;
  user: { id: string; email: string; full_name: string };
  access_token: string;
  refresh_token: string;
}

// Отклонить заявку (админ)
export async function rejectRegistrationRequest(id: string, data: RejectRegistrationRequest) {
  const response = await api.patch(`/registration/requests/${id}/reject`, data);
  return response.data;
}

// Удалить заявку (админ)
export async function deleteRegistrationRequest(id: string) {
  await api.delete(`/registration/requests/${id}`);
}
