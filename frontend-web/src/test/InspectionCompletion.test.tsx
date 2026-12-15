import { beforeEach, describe, expect, it, vi } from 'vitest';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter, Route, Routes } from 'react-router-dom';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';

const getInspectionsMock = vi.fn();
const getInspectionByIdMock = vi.fn();
const completeInspectionMock = vi.fn();
const startInspectionMock = vi.fn();
const updateInspectionMock = vi.fn();
const deleteInspectionMock = vi.fn();
const getChecklistQuestionsMock = vi.fn();
const saveChecklistAnswersMock = vi.fn();

vi.mock('@/api/inspections', () => ({
  getInspections: (...args: unknown[]) => getInspectionsMock(...args),
  getInspectionById: (...args: unknown[]) => getInspectionByIdMock(...args),
  completeInspection: (...args: unknown[]) => completeInspectionMock(...args),
  startInspection: (...args: unknown[]) => startInspectionMock(...args),
  updateInspection: (...args: unknown[]) => updateInspectionMock(...args),
  deleteInspection: (...args: unknown[]) => deleteInspectionMock(...args),
  createInspection: vi.fn(),
  getChecklistQuestions: (...args: unknown[]) => getChecklistQuestionsMock(...args),
  saveChecklistAnswers: (...args: unknown[]) => saveChecklistAnswersMock(...args),
}));

vi.mock('@/components/PhotoUploader', () => ({
  default: () => null,
}));

import InspectionDetailPage from '@/pages/InspectionDetailPage';
import InspectionsPage from '@/pages/InspectionsPage';

const baseInspection = {
  id: 'insp-1',
  inspection_no: 'ИНС-001',
  enterprise_id: 'ent-1',
  department_id: null,
  primary_inspector_id: 'user-1',
  checklist_types: ['workspace'],
  status: 'in_progress',
  started_at: '2026-12-15T08:00:00',
  completed_at: null,
  submitted_at: null,
  created_at: '2026-12-15T07:00:00',
  score: 100,
  violations_count: 0,
  source: 'web',
  workplace: 'Цех 1',
  checklists: [
    {
      id: 'cl-1',
      inspection_id: 'insp-1',
      checklist_id: 'tpl-1',
      checklist_type: 'workspace',
      status: 'in_progress',
      started_at: null,
      completed_at: null,
      checklist_name: 'Рабочее место',
      total_items: 1,
      answered_count: 1,
      answers: [
        {
          id: 'ans-1',
          inspection_checklist_id: 'cl-1',
          checklist_item_id: 'item-1',
          status: 'pass',
          na_subtype: null,
          comment: null,
          answered_at: '2026-12-15T08:05:00',
          is_offline: false,
          synced_at: null,
          photos: [],
        },
      ],
    },
  ],
};

describe('Обновление списка инспекций после завершения', () => {
  beforeEach(() => {
    getInspectionsMock.mockReset();
    getInspectionByIdMock.mockReset();
    completeInspectionMock.mockReset();
    window.confirm = vi.fn(() => true);

    let status = 'in_progress';
    getInspectionByIdMock.mockImplementation(async () => ({
      ...baseInspection,
      status,
    }));
    completeInspectionMock.mockImplementation(async (id: string) => {
      expect(id).toBe('insp-1');
      status = 'completed';
      return { ...baseInspection, status };
    });
    getInspectionsMock.mockImplementation(async () => [
      { ...baseInspection, status },
    ]);
  });

  it('после завершения переходит к списку и показывает новый статус', async () => {
    const queryClient = new QueryClient({
      defaultOptions: {
        queries: {
          staleTime: 5 * 60 * 1000,
          retry: false,
          refetchOnWindowFocus: false,
        },
      },
    });
    // Кэш списка уже содержит устаревшие данные (как при предыдущем визите).
    queryClient.setQueryData(['inspections', 'list', undefined], [baseInspection]);

    const user = userEvent.setup();
    render(
      <QueryClientProvider client={queryClient}>
        <MemoryRouter initialEntries={['/inspections/insp-1']}>
          <Routes>
            <Route path="/inspections/:id" element={<InspectionDetailPage />} />
            <Route path="/inspections" element={<InspectionsPage />} />
          </Routes>
        </MemoryRouter>
      </QueryClientProvider>
    );

    const completeButton = await screen.findByRole('button', {
      name: 'Завершить инспекцию',
    });
    await user.click(completeButton);

    await waitFor(() => {
      expect(getInspectionsMock).toHaveBeenCalled();
    });
    expect(await screen.findByText('Завершена')).toBeInTheDocument();
  });
});
