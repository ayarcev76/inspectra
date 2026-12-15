import { useState, useEffect, useCallback } from 'react';
import {
  Box,
  Typography,
  Paper,
  FormControl,
  InputLabel,
  Select,
  MenuItem,
  TextField,
  Chip,
} from '@mui/material';
import {
  Cancel as CancelIcon,
} from '@mui/icons-material';
import type { ChecklistQuestion } from '@/types/inspection';
import PhotoUploader from './PhotoUploader';

interface AnswerRowProps {
  question: ChecklistQuestion;
  answerValue: {
    status: 'pass' | 'fail' | 'na' | null;
    na_subtype?: string | null;
    comment?: string | null;
  };
  onChange: (field: string, value: unknown) => void;
  isDirty: boolean;
  inspectionStatus?: string;
  readOnly?: boolean;
  /** ID ответа для прикрепления фото (появляется после сохранения ответа). */
  answerId?: string | null;
  /** Ответ установлен автоматически по зависимости пунктов. */
  isAuto?: boolean;
}

interface AnswerButtonProps {
  label: string;
  color: string;
  selected: boolean;
  disabled?: boolean;
  onClick: () => void;
}

function AnswerButton({ label, color, selected, disabled = false, onClick }: AnswerButtonProps) {
  return (
    <Box
      onClick={disabled ? undefined : onClick}
      sx={{
        display: 'inline-flex',
        alignItems: 'center',
        justifyContent: 'center',
        px: 4,
        py: 1.25,
        borderRadius: 2,
        border: '2px solid',
        borderColor: selected ? color : 'divider',
        bgcolor: selected ? color : 'transparent',
        color: selected ? '#fff' : 'text.primary',
        cursor: disabled ? 'not-allowed' : 'pointer',
        fontWeight: 600,
        fontSize: 14,
        lineHeight: 1.5,
        transition: 'all 0.15s ease',
        opacity: disabled ? 0.4 : 1,
        boxShadow: selected ? '0 2px 8px rgba(0,0,0,0.15)' : 'none',
        userSelect: 'none',
        '&:hover': {
          bgcolor: disabled ? 'transparent' : selected ? color : 'action.hover',
          boxShadow: selected ? '0 4px 12px rgba(0,0,0,0.2)' : 'none',
        },
      }}
    >
      {label}
    </Box>
  );
}

export default function AnswerRow({
  question,
  answerValue,
  onChange,
  isDirty,
  inspectionStatus,
  readOnly = false,
  answerId = null,
  isAuto = false,
}: AnswerRowProps) {
  const hasStopWork = question.flags?.stop_work ?? false;
  const hasGrossViolation = question.flags?.gross_violation ?? false;
  const allowNa = question.flags?.allow_na ?? false;
  const photoRequiredYes = question.flags?.photo_required_yes ?? false;
  const photoRequiredNo = question.flags?.photo_required_no ?? false;

  // Track if user is actively editing to prevent auto-save on undo
  const [isEditing, setIsEditing] = useState(false);
  const isCompleted = inspectionStatus === 'completed' || inspectionStatus === 'archived';
  const isLocked = readOnly || isCompleted || isAuto;

  const autoAnswerLabel =
    answerValue.status === 'pass'
      ? 'Да'
      : answerValue.status === 'fail'
      ? 'Нет'
      : answerValue.status === 'na'
      ? `Не применимо — ${
          answerValue.na_subtype === 'not_required'
            ? 'Не требуется'
            : answerValue.na_subtype === 'no_data'
            ? 'Нет данных'
            : '—'
        }`
      : '—';

  const handleSelect = useCallback((status: 'pass' | 'fail' | 'na') => {
    onChange('status', status);
    setIsEditing(true);
  }, [onChange]);

  const handleUndo = useCallback(() => {
    onChange('status', null);
    onChange('na_subtype', null);
    onChange('comment', null);
  }, [onChange]);

  // Clear isEditing after debounce window
  useEffect(() => {
    if (!isEditing) return;
    const timer = setTimeout(() => setIsEditing(false), 1000);
    return () => clearTimeout(timer);
  }, [isEditing]);

  const isSelected = (status: 'pass' | 'fail' | 'na') => answerValue.status === status;

  return (
    <Paper
      variant="outlined"
      sx={{
        mb: 1.5,
        p: 2,
        bgcolor: isAuto ? 'grey.100' : isDirty ? '#fffde7' : 'background.default',
        borderColor: isAuto ? 'grey.300' : undefined,
        transition: 'background-color 0.2s',
      }}
    >
      {/* Question header */}
      <Box sx={{ display: 'flex', alignItems: 'flex-start', gap: 1.5, mb: 1.5 }}>
        <Typography
          variant="body1"
          sx={{
            flex: 1,
            fontWeight: 500,
            lineHeight: 1.5,
            color: isAuto ? 'text.disabled' : undefined,
          }}
        >
          {question.item_number ? `${question.item_number}. ` : ''}
          {question.question}
        </Typography>
        {isAuto && (
          <Chip
            size="small"
            label={`Автоматический ответ: ${autoAnswerLabel}`}
            sx={{ bgcolor: 'grey.300', color: 'text.secondary', fontWeight: 500 }}
          />
        )}
      </Box>

      {/* Warning badges */}
      {(hasStopWork || hasGrossViolation) && answerValue.status === 'fail' && (
        <Box sx={{ mb: 1.5, display: 'flex', gap: 1, flexWrap: 'wrap' }}>
          {hasStopWork && (
            <Paper
              elevation={0}
              sx={{
                flex: 1,
                minWidth: 200,
                px: 1.5,
                py: 0.75,
                bgcolor: 'error.light',
                color: 'error.contrastText',
                fontSize: 12,
                borderRadius: 1,
              }}
            >
              ⚠ Внимание! Ответ «Нет» требует остановки работ
            </Paper>
          )}
          {hasGrossViolation && (
            <Paper
              elevation={0}
              sx={{
                flex: 1,
                minWidth: 200,
                px: 1.5,
                py: 0.75,
                bgcolor: 'error.light',
                color: 'error.contrastText',
                fontSize: 12,
                borderRadius: 1,
              }}
            >
              ⚠ Внимание! Грубое нарушение!
            </Paper>
          )}
        </Box>
      )}

      {/* Answer buttons */}
      {!answerValue.status ? (
        /* Not answered — show all buttons */
        <Box sx={{ display: 'flex', gap: 1, flexWrap: 'wrap' }}>
          <AnswerButton
            label="Да"
            color="#2e7d32"
            selected={false}
            disabled={isLocked}
            onClick={() => handleSelect('pass')}
          />
          <AnswerButton
            label="Нет"
            color="#c62828"
            selected={false}
            disabled={isLocked}
            onClick={() => handleSelect('fail')}
          />
          {allowNa && (
            <AnswerButton
              label="Не применимо"
              color="#757575"
              selected={false}
              disabled={isLocked}
              onClick={() => handleSelect('na')}
            />
          )}
        </Box>
      ) : (
        /* Answered — show selected + undo */
        <Box sx={{ display: 'flex', gap: 1, flexWrap: 'wrap', alignItems: 'center' }}>
          <AnswerButton
            label="Да"
            color="#2e7d32"
            selected={isSelected('pass')}
            onClick={() => {}}
          />
          <AnswerButton
            label="Нет"
            color="#c62828"
            selected={isSelected('fail')}
            onClick={() => {}}
          />
          {(allowNa || isAuto) && (
            <AnswerButton
              label="Не применимо"
              color="#757575"
              selected={isSelected('na')}
              onClick={() => {}}
            />
          )}
          {!isLocked && (
            <Box
              onClick={handleUndo}
              sx={{
                display: 'flex',
                alignItems: 'center',
                gap: 0.5,
                px: 1.5,
                py: 0.75,
                borderRadius: 2,
                border: '1.5px solid',
                borderColor: 'text.disabled',
                color: 'text.disabled',
                cursor: 'pointer',
                fontSize: 12,
                fontWeight: 500,
                transition: 'all 0.15s ease',
                userSelect: 'none',
                '&:hover': {
                  borderColor: 'error.main',
                  color: 'error.main',
                  bgcolor: 'error.lighter',
                },
              }}
            >
              <CancelIcon fontSize="small" />
              Отмена
            </Box>
          )}
        </Box>
      )}

      {/* FAIL comment (required) */}
      {answerValue.status === 'fail' && (
        isLocked ? (
          <Box
            sx={{
              mt: 1,
              mb: 1,
              p: 1.5,
              borderRadius: 1,
              bgcolor: 'background.paper',
              border: '1px solid',
              borderColor: 'error.main',
            }}
          >
            <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mb: 0.5 }}>
              Комментарий к нарушению
            </Typography>
            <Typography variant="body2" sx={{ color: 'text.primary', whiteSpace: 'pre-wrap' }}>
              {answerValue.comment?.trim() ? answerValue.comment : '—'}
            </Typography>
          </Box>
        ) : (
          <TextField
            fullWidth
            multiline
            rows={2}
            placeholder="Комментарий к нарушению (обязательно)"
            value={answerValue.comment || ''}
            onChange={(e) => onChange('comment', e.target.value)}
            error={!answerValue.comment || !answerValue.comment.trim()}
            helperText={!answerValue.comment || !answerValue.comment.trim() ? 'Комментарий обязателен при ответе «Нет»' : ''}
            sx={{
              mt: 1,
              mb: 1,
              '& .MuiOutlinedInput-root': {
                color: 'text.primary',
                bgcolor: 'background.paper',
                '& fieldset': { borderColor: 'error.main' },
                '&:hover fieldset': { borderColor: 'error.dark' },
                '&.Mui-focused fieldset': { borderColor: 'error.dark' },
              },
              '& .MuiInputBase-input': {
                color: 'text.primary',
                fontSize: 14,
              },
              '& .MuiFormHelperText-root': {
                color: 'error.main',
                fontSize: 12,
              },
            }}
          />
        )
      )}

      {/* NA subtype */}
      {answerValue.status === 'na' && (allowNa || isAuto) && (
        isLocked ? (
          <Box
            sx={{
              mt: 1,
              mb: 1,
              p: 1.5,
              borderRadius: 1,
              bgcolor: 'background.paper',
              border: '1px solid',
              borderColor: 'divider',
            }}
          >
            <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mb: 0.5 }}>
              Причина Н/П
            </Typography>
            <Typography variant="body2" sx={{ color: 'text.primary' }}>
              {answerValue.na_subtype === 'not_required'
                ? 'Не требуется'
                : answerValue.na_subtype === 'no_data'
                ? 'Нет данных'
                : '—'}
            </Typography>
          </Box>
        ) : (
          <FormControl fullWidth size="small" sx={{ mt: 1, mb: 1 }}>
            <InputLabel>Причина Н/П</InputLabel>
            <Select
              value={answerValue.na_subtype || ''}
              label="Причина Н/П"
              onChange={(e) => onChange('na_subtype', e.target.value)}
              sx={{
                '& .MuiOutlinedInput-notchedOutline': { borderColor: 'divider' },
              }}
            >
              <MenuItem value="not_required">Не требуется</MenuItem>
              <MenuItem value="no_data">Нет данных</MenuItem>
            </Select>
          </FormControl>
        )
      )}

      {/* Photos: обязательны только по флагам пункта для «Да» или «Нет» */}
      {answerValue.status && (
        <PhotoUploader
          answerId={answerId}
          readOnly={isLocked}
          required={
            !isAuto &&
            ((photoRequiredYes && answerValue.status === 'pass') ||
              (photoRequiredNo && answerValue.status === 'fail'))
          }
        />
      )}

      {/* Time estimate */}
      {question.time_estimate && (
        <Typography variant="caption" color="text.secondary" sx={{ mt: 1, display: 'block' }}>
          Оценка: {Math.ceil((question.time_estimate.estimated_seconds || 15) / 60)} мин
        </Typography>
      )}
    </Paper>
  );
}
