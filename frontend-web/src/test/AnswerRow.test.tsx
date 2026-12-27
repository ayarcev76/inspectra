import { useState } from 'react';
import { describe, expect, it, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';

vi.mock('@/components/PhotoUploader', () => ({
  default: ({ required }: { required?: boolean }) => (
    <div data-testid="photo-uploader" data-required={String(!!required)} />
  ),
}));

import AnswerRow from '@/components/AnswerRow';
import type { ChecklistQuestion } from '@/types/inspection';

const baseQuestion: ChecklistQuestion = {
  item_id: 'item-1',
  section_name: 'Раздел',
  section_order: 0,
  question: 'Вопрос',
  order_index: 0,
  item_number: '1.1',
  category: null,
  flags: {
    id: 'flags-1',
    item_id: 'item-1',
    stop_work: false,
    gross_violation: false,
    safety_rule_id: null,
    photo_required_yes: true,
    photo_required_no: false,
    allow_na: false,
    created_at: '2026-01-01',
    updated_at: '2026-01-01',
  },
  normative_refs: [],
  time_estimate: null,
  answer: null,
};

function renderRow(status: 'pass' | 'fail', flags: typeof baseQuestion.flags) {
  return render(
    <AnswerRow
      question={{ ...baseQuestion, flags }}
      answerValue={{ status }}
      onChange={() => {}}
      isDirty={false}
      inspectionStatus="in_progress"
    />
  );
}

describe('AnswerRow — обязательность фото по флагам шаблона', () => {
  it('фото_да=true, фото_нет=false: при «Нет» фото не обязательно', () => {
    const { getByTestId } = renderRow('fail', baseQuestion.flags);
    expect(getByTestId('photo-uploader')).toHaveAttribute('data-required', 'false');
  });

  it('фото_да=true: при «Да» фото обязательно', () => {
    const { getByTestId } = renderRow('pass', baseQuestion.flags);
    expect(getByTestId('photo-uploader')).toHaveAttribute('data-required', 'true');
  });

  it('фото_нет=true: при «Нет» фото обязательно', () => {
    const { getByTestId } = renderRow('fail', {
      ...baseQuestion.flags!,
      photo_required_yes: false,
      photo_required_no: true,
    });
    expect(getByTestId('photo-uploader')).toHaveAttribute('data-required', 'true');
  });
});

type AnswerValue = {
  status: 'pass' | 'fail' | 'na' | null;
  na_subtype?: string | null;
  comment?: string | null;
};

function AnswerRowHarness({ flags }: { flags: ChecklistQuestion['flags'] }) {
  const [value, setValue] = useState<AnswerValue>({
    status: null,
    na_subtype: null,
    comment: null,
  });
  return (
    <AnswerRow
      question={{ ...baseQuestion, flags }}
      answerValue={value}
      onChange={(field, next) =>
        setValue((prev) => ({ ...prev, [field]: next }) as AnswerValue)
      }
      isDirty={false}
      inspectionStatus="in_progress"
    />
  );
}

describe('AnswerRow — выбор причины «Не применимо»', () => {
  it('кнопка раскрывает список причин и сохраняет выбранную', async () => {
    const user = userEvent.setup();
    render(
      <AnswerRowHarness
        flags={{ ...baseQuestion.flags!, allow_na: true }}
      />,
    );

    await user.click(screen.getByText('Не применимо'));
    expect(screen.getByText('Не требуется')).toBeInTheDocument();
    expect(screen.getByText('Нет данных')).toBeInTheDocument();
    expect(screen.getByText('Невозможно проверить')).toBeInTheDocument();

    await user.click(screen.getByText('Нет данных'));
    expect(
      await screen.findByText('Не применимо — Нет данных'),
    ).toBeInTheDocument();
    expect(screen.queryByText('Причина Н/П')).not.toBeInTheDocument();
  });
});
