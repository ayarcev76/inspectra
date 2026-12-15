import {
  Box,
  Paper,
  Typography,
  LinearProgress,
  Button,
  Alert,
  Chip,
} from '@mui/material';
import { CheckCircle as CheckCircleIcon } from '@mui/icons-material';

interface ScoreBarProps {
  answeredCount: number;
  totalCount: number;
  score: number;
  violationsCount: number;
  warnings: string[];
  hasChanges: boolean;
  allAnswered: boolean;
  onSave: () => void;
  onComplete?: () => void;
  saving?: boolean;
  readOnly?: boolean;
}

export default function ScoreBar({
  answeredCount,
  totalCount,
  score,
  violationsCount,
  warnings,
  hasChanges,
  allAnswered,
  onSave,
  onComplete,
  saving = false,
  readOnly = false,
}: ScoreBarProps) {
  const progressPercent = totalCount > 0 ? (answeredCount / totalCount) * 100 : 0;

  const scoreColor =
    score >= 85 ? 'success.main' : score >= 60 ? 'warning.main' : 'error.main';

  return (
    <Paper
      variant="outlined"
      sx={{
        position: 'sticky',
        bottom: 0,
        zIndex: 10,
        p: 2,
        bgcolor: 'background.paper',
        borderTop: 2,
        borderColor: scoreColor,
      }}
    >
      {/* Progress */}
      <Box sx={{ mb: 1.5 }}>
        <Box sx={{ display: 'flex', justifyContent: 'space-between', mb: 0.5 }}>
          <Typography variant="body2" color="text.secondary">
            Прогресс: {answeredCount}/{totalCount} отвечено
          </Typography>
          <Typography variant="body2" sx={{ fontWeight: 600, color: scoreColor }}>
            {score}%
          </Typography>
        </Box>
        <LinearProgress
          variant="determinate"
          value={progressPercent}
          sx={{
            height: 6,
            borderRadius: 3,
            bgcolor: 'action.disabledBackground',
            '& .MuiLinearProgress-bar': {
              borderRadius: 3,
              bgcolor: scoreColor,
            },
          }}
        />
      </Box>

      {/* Violations count */}
      {violationsCount > 0 && (
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 1.5 }}>
          <Chip
            label={`Нарушения: ${violationsCount}`}
            size="small"
            color="error"
            variant="outlined"
            sx={{ fontSize: 0.8 }}
          />
        </Box>
      )}

      {/* Warnings */}
      {warnings.length > 0 && (
        <Box sx={{ mb: 1.5 }}>
          {warnings.map((w, i) => (
            <Alert
              key={i}
              severity={w.includes('остановки') || w.includes('Грубое') ? 'error' : 'warning'}
              sx={{ mb: 0.5, fontSize: 0.8 }}
            >
              {w}
            </Alert>
          ))}
        </Box>
      )}

      {/* Action buttons */}
      <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
          <CheckCircleIcon
            sx={{
              color: allAnswered ? 'success.main' : 'text.disabled',
              fontSize: 20,
            }}
          />
          <Typography variant="body2" color="text.secondary">
            {allAnswered
              ? 'Все вопросы отвечены'
              : `Неотвеченных вопросов: ${Math.max(totalCount - answeredCount, 0)}`}
          </Typography>
        </Box>
        {readOnly ? (
          <Chip label="Только просмотр" size="small" variant="outlined" />
        ) : (
          <Box sx={{ display: 'flex', gap: 1 }}>
            <Button
              variant="outlined"
              onClick={onSave}
              disabled={(!hasChanges && !allAnswered) || saving}
              size="small"
            >
              {saving ? 'Сохранение...' : 'Сохранить'}
            </Button>
            {onComplete && allAnswered && (
              <Button
                variant="contained"
                onClick={onComplete}
                disabled={saving}
                size="small"
                sx={{
                  background: `linear-gradient(135deg, #2e7d32 0%, #1b5e20 100%)`,
                }}
              >
                Завершить чек-лист
              </Button>
            )}
          </Box>
        )}
      </Box>
    </Paper>
  );
}
