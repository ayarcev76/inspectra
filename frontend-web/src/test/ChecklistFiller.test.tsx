import { describe, expect, it, vi, beforeEach } from 'vitest';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';

const getQuestionsMock = vi.fn();
const saveAnswersMock = vi.fn();

vi.mock('@/api/inspections', () => ({
  getChecklistQuestions: (...args: unknown[]) => getQuestionsMock(...args),
  saveChecklistAnswers: (...args: unknown[]) => saveAnswersMock(...args),
}));

vi.mock('@/components/PhotoUploader', () => ({
  default: () => <div data-testid="photo-uploader" />,
}));

import ChecklistFiller from '@/components/ChecklistFiller';

const questions = {
  checklist_id: 'cl-1',
  checklist_type_code: 'workspace',
  checklist_name: 'Рабочее место',
  sections: [
    {
      section_id: 'sec-1',
      section_name: 'Раздел 1',
      order_index: 0,
      description: null,
      questions: [
        {
          item_id: 'item-1',
          section_name: 'Раздел 1',
          section_order: 0,
          question: 'Надет ли шлем?',
          order_index: 0,
          item_number: '1.1',
          category: null,
          flags: {
            item_id: 'item-1',
            stop_work: false,
            gross_violation: false,
            safety_rule_id: null,
            photo_required_yes: false,
            photo_required_no: false,
            allow_na: false,
          },
          normative_refs: [],
          time_estimate: null,
          answer: null,
        },
      ],
    },
  ],
};

describe('ChecklistFiller', () => {
  beforeEach(() => {
    getQuestionsMock.mockReset();
    saveAnswersMock.mockReset();
  });

  it('загружает вопросы, показывает неотвеченные и сохраняет ответ', async () => {
    getQuestionsMock.mockResolvedValue(questions);
    saveAnswersMock.mockResolvedValue({
      score: 100,
      violations_count: 0,
      answered_count: 1,
      total_count: 1,
      warnings: [],
      answer_ids: { 'item-1': 'ans-1' },
    });

    const user = userEvent.setup();
    render(
      <ChecklistFiller
        inspectionId="ins-1"
        checklistId="cl-1"
        inspectionStatus="in_progress"
      />
    );

    expect(await screen.findByText('Рабочее место')).toBeInTheDocument();
    expect(screen.getByText('Надет ли шлем?', { exact: false })).toBeInTheDocument();
    expect(screen.getByText('Неотвеченных вопросов: 1')).toBeInTheDocument();

    await user.click(screen.getByText('Да'));

    await waitFor(
      () => {
        expect(saveAnswersMock).toHaveBeenCalled();
      },
      { timeout: 2000 }
    );

    const [checklistId, answers] = saveAnswersMock.mock.calls[0];
    expect(checklistId).toBe('cl-1');
    expect(answers).toEqual([
      expect.objectContaining({
        checklist_item_id: 'item-1',
        status: 'pass',
      }),
    ]);
  });

  it('показывает ошибку конфликта 409 при сохранении', async () => {
    getQuestionsMock.mockResolvedValue(questions);
    saveAnswersMock.mockRejectedValue(
      Object.assign(new Error('Conflict'), {
        response: {
          status: 409,
          data: {
            error: {
              code: 'CONFLICT',
              message: 'Редактирование доступно только для инспекции в статусе «В работе»',
            },
          },
        },
      })
    );

    const user = userEvent.setup();
    render(
      <ChecklistFiller
        inspectionId="ins-1"
        checklistId="cl-1"
        inspectionStatus="in_progress"
      />
    );

    await screen.findByText('Рабочее место');
    await user.click(screen.getByText('Да'));

    expect(
      await screen.findByText(
        'Редактирование доступно только для инспекции в статусе «В работе»',
        {},
        { timeout: 2000 }
      )
    ).toBeInTheDocument();
  });

  it('в статусе draft ответы недоступны для ввода', async () => {
    getQuestionsMock.mockResolvedValue(questions);
    render(
      <ChecklistFiller
        inspectionId="ins-1"
        checklistId="cl-1"
        inspectionStatus="draft"
      />
    );
    await screen.findByText('Рабочее место');
    expect(screen.getByText('Только просмотр')).toBeInTheDocument();
  });
});
