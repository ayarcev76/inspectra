import { beforeEach, describe, expect, it, vi } from 'vitest';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter, Route, Routes } from 'react-router-dom';

const getChecklistByIdMock = vi.fn();
const getChecklistsMock = vi.fn();
const updateChecklistMock = vi.fn();
const createChecklistMock = vi.fn();
const getChecklistTypesMock = vi.fn();

vi.mock('@/api/checklists', () => ({
  getChecklistById: (...args: unknown[]) => getChecklistByIdMock(...args),
  getChecklists: (...args: unknown[]) => getChecklistsMock(...args),
  updateChecklist: (...args: unknown[]) => updateChecklistMock(...args),
  createChecklist: (...args: unknown[]) => createChecklistMock(...args),
}));

vi.mock('@/api/checklistTypes', () => ({
  getChecklistTypes: (...args: unknown[]) => getChecklistTypesMock(...args),
}));

vi.mock('@/hooks/useChecklists', () => ({
  useSafetyRules: () => ({ data: [] }),
}));

import ChecklistEditorPage from '@/pages/ChecklistEditorPage';

const checklist = {
  id: 'cl-1',
  name: 'Шаблон 1',
  type: 'hot_work',
  version: 1,
  is_active: false,
  enterprise_id: null,
  created_at: '2026-01-01',
  updated_at: '2026-01-01',
  sections: [
    {
      id: 'sec-1',
      checklist_id: 'cl-1',
      name: 'Раздел 1',
      order_index: 0,
      description: null,
      created_at: '2026-01-01',
      updated_at: '2026-01-01',
      items: [
        {
          id: 'item-1',
          section_id: 'sec-1',
          question: 'Вопрос 1',
          order_index: 0,
          category: null,
          created_at: '2026-01-01',
          updated_at: '2026-01-01',
          normative_refs: [
            {
              id: 'nt-1',
              item_id: 'item-1',
              normative_doc: 'ПОТ',
              normative_clause: '1.1',
              normative_text: null,
              created_at: '2026-01-01',
              updated_at: '2026-01-01',
            },
          ],
        },
      ],
    },
  ],
};

describe('ChecklistEditorPage', () => {
  beforeEach(() => {
    getChecklistByIdMock.mockReset();
    getChecklistsMock.mockReset();
    updateChecklistMock.mockReset();
    createChecklistMock.mockReset();
    getChecklistTypesMock.mockReset();
    getChecklistTypesMock.mockResolvedValue([
      { code: 'hot_work', name: 'Огневые работы' },
      { code: 'workspace', name: 'Рабочее место' },
    ]);
    getChecklistByIdMock.mockResolvedValue(checklist);
    getChecklistsMock.mockResolvedValue([]);
    updateChecklistMock.mockResolvedValue(checklist);
  });

  it('при обновлении отправляет type_code и is_active', async () => {
    const user = userEvent.setup();
    render(
      <MemoryRouter initialEntries={['/checklists/cl-1/edit']}>
        <Routes>
          <Route path="/checklists/:id/edit" element={<ChecklistEditorPage />} />
          <Route path="/checklists" element={<div>Список</div>} />
        </Routes>
      </MemoryRouter>
    );

    const saveButton = await screen.findByRole('button', { name: 'Сохранить шаблон' });
    await user.click(saveButton);

    await waitFor(() => {
      expect(updateChecklistMock).toHaveBeenCalled();
    });
    const [id, payload] = updateChecklistMock.mock.calls[0];
    expect(id).toBe('cl-1');
    expect(payload.type_code).toBe('hot_work');
    expect(payload.is_active).toBe(false);
    expect(payload.name).toBe('Шаблон 1');
  });
});
