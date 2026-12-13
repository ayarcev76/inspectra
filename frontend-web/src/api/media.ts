import api from './client';
import type { InspectionPhoto } from '@/types/inspection';

/**
 * Загрузить фото к ответу на пункт чек-листа (multipart/form-data).
 */
export async function uploadPhoto(answerId: string, file: File): Promise<InspectionPhoto> {
  const form = new FormData();
  form.append('answer_id', answerId);
  form.append('file', file);
  const response = await api.post<InspectionPhoto>('/media/upload', form, {
    headers: { 'Content-Type': 'multipart/form-data' },
  });
  return response.data;
}

/**
 * Получить список фото для ответа.
 */
export async function getAnswerPhotos(answerId: string): Promise<InspectionPhoto[]> {
  const response = await api.get<InspectionPhoto[]>(`/media/answer/${answerId}/photos`);
  return response.data;
}

/**
 * Удалить фото (запись + объект в хранилище).
 */
export async function deletePhoto(photoId: string): Promise<void> {
  await api.delete(`/media/${photoId}`);
}

/**
 * Получить содержимое фото через backend (proxy) как blob-URL.
 *
 * Изображения защищены JWT, поэтому обычный <img src> без заголовка
 * авторизации не подходит — файл загружается через axios и превращается
 * в object URL. Вызывающая сторона должна освободить URL через
 * URL.revokeObjectURL().
 */
export async function fetchPhotoBlobUrl(photoId: string): Promise<string> {
  const response = await api.get(`/media/${photoId}/content`, {
    responseType: 'blob',
  });
  return URL.createObjectURL(response.data as Blob);
}

/**
 * Прямой URL содержимого фото (для случая, когда авторизация не требуется).
 */
export function getPhotoContentUrl(photoId: string): string {
  const base = import.meta.env.VITE_API_BASE_URL || '/api/v1';
  return `${base}/media/${photoId}/content`;
}
