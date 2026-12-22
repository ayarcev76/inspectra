import { useState, useEffect, useCallback, useRef } from 'react';
import {
  Box,
  Typography,
  Accordion,
  AccordionSummary,
  AccordionDetails,
  CircularProgress,
  Alert,
} from '@mui/material';
import { ExpandMore as ExpandMoreIcon } from '@mui/icons-material';
import { getChecklistQuestions, saveChecklistAnswers } from '@/api/inspections';
import type {
  ChecklistQuestions,
  SectionGroup,
  ChecklistQuestion,
  AnswerSaveResponse,
  AnswerSaveRequest,
} from '@/types/inspection';
import AnswerRow from './AnswerRow';
import ScoreBar from './ScoreBar';
import { calculateChecklistStats } from '@/utils/score';
import { recomputeAutoAnswers } from '@/utils/checklistDependencies';
import { checklistTypeLabel } from '@/utils/checklistTypeLabel';
import { getApiErrorMessage } from '@/api/client';

function isConflictError(err: unknown): boolean {
  return (
    typeof err === 'object' &&
    err !== null &&
    (err as { response?: { status?: number } }).response?.status === 409
  );
}

interface ChecklistFillerProps {
  inspectionId: string;
  checklistId: string;
  onSaveComplete?: (response: AnswerSaveResponse) => void;
  onAllComplete?: () => void;
  inspectionStatus?: string;
  readOnly?: boolean;
}

// Debounce helper
function useDebounce<T>(value: T, delay: number): T {
  const [debounced, setDebounced] = useState(value);
  useEffect(() => {
    const timer = setTimeout(() => setDebounced(value), delay);
    return () => clearTimeout(timer);
  }, [value, delay]);
  return debounced;
}

export default function ChecklistFiller({
  inspectionId,
  checklistId,
  onSaveComplete,
  onAllComplete,
  inspectionStatus,
  readOnly = false,
}: ChecklistFillerProps) {
  const [data, setData] = useState<ChecklistQuestions | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);
  const [expandedSections, setExpandedSections] = useState<Record<string, boolean>>({});

  // Local answers state: key = item_id, value = answer object (status can be null = not answered)
  const [answers, setAnswers] = useState<Record<string, {
    status: 'pass' | 'fail' | 'na' | null;
    na_subtype?: string | null;
    comment?: string | null;
    is_auto?: boolean;
  }>>({});

  // Соответствие item_id -> answer_id (для прикрепления фото)
  const [answerIds, setAnswerIds] = useState<Record<string, string>>({});

  const lastSavedRef = useRef<string>('');
  const answersRef = useRef(answers);
  answersRef.current = answers;
  const savingRef = useRef(saving);
  savingRef.current = saving;
  const debouncedAnswers = useDebounce(
    JSON.stringify(answers),
    500
  );

  // Load questions
  useEffect(() => {
    let cancelled = false;
    (async () => {
      try {
        setLoading(true);
        setError(null);
        const questions = await getChecklistQuestions(inspectionId, checklistId);
        if (cancelled) return;
        setData(questions);

        // Initialize answers from existing data
        const initAnswers: Record<string, typeof answers[string]> = {};
        const initAnswerIds: Record<string, string> = {};
        for (const section of questions.sections) {
          for (const q of section.questions) {
            if (q.answer) {
              initAnswers[q.item_id] = {
                status: q.answer.status as 'pass' | 'fail' | 'na',
                na_subtype: q.answer.na_subtype,
                comment: q.answer.comment,
                is_auto: q.answer.is_auto ?? false,
              };
              if (q.answer.id) {
                initAnswerIds[q.item_id] = q.answer.id;
              }
            }
          }
        }
        setAnswers(initAnswers);
        setAnswerIds(initAnswerIds);
        lastSavedRef.current = JSON.stringify(initAnswers);
      } catch (err: unknown) {
        if (!cancelled) {
          setError(err instanceof Error ? err.message : 'Ошибка загрузки вопросов');
        }
      } finally {
        if (!cancelled) setLoading(false);
      }
    })();
    return () => { cancelled = true; };
  }, [inspectionId, checklistId]);

  // Отвечать можно только у инспекции «В работе».
  const effectiveReadOnly =
    readOnly || (inspectionStatus !== undefined && inspectionStatus !== 'in_progress');

  // Auto-save on debounced change
  useEffect(() => {
    if (effectiveReadOnly) return;
    if (debouncedAnswers !== lastSavedRef.current && Object.keys(answers).length > 0) {
      handleAutoSave();
    }
  }, [debouncedAnswers, effectiveReadOnly]);

  const handleAutoSave = useCallback(async () => {
    if (!data || savingRef.current) return;
    setSaving(true);
    try {
      const currentAnswers = answersRef.current;
      const answersArray = Object.entries(currentAnswers)
        .filter(([_, answer]) => answer.status !== null)
        .map(([item_id, answer]) => ({
          checklist_item_id: item_id,
          status: answer.status,
          na_subtype: answer.na_subtype || undefined,
          comment: answer.comment || undefined,
          is_auto: answer.is_auto === true,
        }));
      const safeAnswers: AnswerSaveRequest['answers'] = answersArray as AnswerSaveRequest['answers'];
      const response = await saveChecklistAnswers(checklistId, safeAnswers);
      if (response.answer_ids) {
        setAnswerIds((prev) => ({ ...prev, ...response.answer_ids }));
      }
      lastSavedRef.current = JSON.stringify(currentAnswers);
    } catch (err: unknown) {
      // Конфликт версий/статуса показываем сразу, сетевые ошибки — тихо.
      if (isConflictError(err)) {
        setError(getApiErrorMessage(err, 'Инспекция уже изменена'));
      }
    } finally {
      setSaving(false);
    }
  }, [data, checklistId]);

  const handleManualSave = useCallback(async () => {
    if (!data) return;
    setSaving(true);
    try {
      const currentAnswers = answersRef.current;
      const answersArray = Object.entries(currentAnswers)
        .filter(([_, answer]) => answer.status !== null)
        .map(([item_id, answer]) => ({
          checklist_item_id: item_id,
          status: answer.status,
          na_subtype: answer.na_subtype || undefined,
          comment: answer.comment || undefined,
          is_auto: answer.is_auto === true,
        }));
      const safeAnswers: AnswerSaveRequest['answers'] = answersArray as AnswerSaveRequest['answers'];
      const response = await saveChecklistAnswers(checklistId, safeAnswers);
      if (response.answer_ids) {
        setAnswerIds((prev) => ({ ...prev, ...response.answer_ids }));
      }
      lastSavedRef.current = JSON.stringify(currentAnswers);
      onSaveComplete?.(response);
    } catch (err: unknown) {
      setError(
        isConflictError(err)
          ? getApiErrorMessage(
              err,
              'Инспекция уже изменена. Обновите страницу и заполните чек-лист заново.'
            )
          : getApiErrorMessage(err, 'Ошибка сохранения')
      );
    } finally {
      setSaving(false);
    }
  }, [data, checklistId, onSaveComplete]);

  const dependencies = data?.dependencies ?? [];

  const handleAnswerChange = useCallback((itemId: string, field: string, value: unknown) => {
    setAnswers((prev) => {
      const existing = prev[itemId];
      // Автоответ жёстко зафиксирован, пока активен триггер.
      if (existing?.is_auto) return prev;
      let next: typeof prev;
      if (!existing) {
        if (field !== 'status') return prev;
        // Первый выбор — устанавливаем переданное значение как status
        next = {
          ...prev,
          [itemId]: {
            status: value as 'pass' | 'fail' | 'na',
            na_subtype: null,
            comment: null,
            is_auto: false,
          },
        };
      } else {
        next = {
          ...prev,
          [itemId]: { ...existing, [field]: value, is_auto: false },
        };
      }
      return recomputeAutoAnswers(dependencies, next);
    });
  }, [dependencies]);

  // Calculate stats
  const allQuestions: ChecklistQuestion[] = data
    ? data.sections.flatMap((s) => s.questions)
    : [];
  const answeredCount = Object.values(answers).filter((a) => a.status !== null).length;
  const totalCount = allQuestions.length;
  const allAnswered = totalCount > 0 && answeredCount === totalCount;

  const scoreStats = data
    ? calculateChecklistStats(answers, data.sections)
    : { passed: 0, failed: 0, violations: 0, score: 0 };
  const violationsCount = scoreStats.violations;
  const score = scoreStats.score;
  const hasChanges = JSON.stringify(answers) !== lastSavedRef.current;

  if (loading) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', p: 4 }}>
        <CircularProgress />
      </Box>
    );
  }

  if (error) {
    return (
      <Alert severity="error" sx={{ m: 2 }}>{error}</Alert>
    );
  }

  if (!data) {
    return (
      <Box sx={{ p: 4, textAlign: 'center' }}>
        <Typography color="text.secondary">Нет данных</Typography>
      </Box>
    );
  }

  return (
    <Box sx={{ pb: 4 }}>
      {/* Header */}
      <Box sx={{ px: 2, py: 2 }}>
        <Typography variant="h6" sx={{ fontWeight: 600, mb: 0.5 }}>
          {data.checklist_name}
        </Typography>
        {checklistTypeLabel(data.checklist_type_code) !== data.checklist_name && (
          <Typography variant="body2" color="text.secondary">
            {checklistTypeLabel(data.checklist_type_code)}
          </Typography>
        )}
      </Box>

      {/* Sections */}
      {data.sections.map((section: SectionGroup, sectionIndex: number) => (
        <Accordion
          key={section.section_id}
          expanded={expandedSections[section.section_id] ?? false}
          onChange={() => {
            setExpandedSections(prev => ({
              ...prev,
              [section.section_id]: !prev[section.section_id],
            }));
          }}
          sx={{ border: 'none', borderBottom: '1px solid #e0e0e0' }}
        >
          <AccordionSummary expandIcon={<ExpandMoreIcon />}>
            <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
              <Typography variant="subtitle1" sx={{ fontWeight: 600 }}>
                {sectionIndex + 1}. {section.section_name}
              </Typography>
              <Typography variant="body2" color="text.secondary">
                ({section.questions.length})
              </Typography>
            </Box>
          </AccordionSummary>
          <AccordionDetails>
            {section.questions.map((q) => {
              const answerValue = answers[q.item_id] || { status: null, na_subtype: null, comment: null };
              return (
                <AnswerRow
                  key={q.item_id}
                  question={q}
                  answerValue={answerValue}
                  onChange={(field, value) => handleAnswerChange(q.item_id, field, value)}
                  isDirty={!effectiveReadOnly && JSON.stringify(answers) !== lastSavedRef.current}
                  inspectionStatus={inspectionStatus}
                  readOnly={effectiveReadOnly}
                  answerId={answerIds[q.item_id] || q.answer?.id || null}
                  isAuto={answerValue.is_auto === true}
                />
              );
            })}
          </AccordionDetails>
        </Accordion>
      ))}

      {/* ScoreBar sticky footer */}
      <ScoreBar
        answeredCount={answeredCount}
        totalCount={totalCount}
        score={score}
        violationsCount={violationsCount}
        warnings={[]}
        hasChanges={hasChanges}
        allAnswered={allAnswered}
        onSave={handleManualSave}
        onComplete={onAllComplete}
        saving={saving}
        readOnly={effectiveReadOnly}
      />
    </Box>
  );
}
