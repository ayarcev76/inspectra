import { useCallback, useEffect, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  CircularProgress,
  Paper,
  Typography,
} from '@mui/material';
import { FactCheck as FactCheckIcon } from '@mui/icons-material';
import { useNavigate, useParams } from 'react-router-dom';
import { useQueryClient } from '@tanstack/react-query';
import { getInspectionById } from '@/api/inspections';
import { getApiErrorMessage } from '@/api/client';
import type { AnswerSaveResponse, Inspection } from '@/types/inspection';
import PageHeader from '@/components/PageHeader';
import ChecklistFiller from '@/components/ChecklistFiller';
import { checklistTypeLabel } from '@/utils/checklistTypeLabel';

export default function InspectionChecklistPage() {
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { id, checklistId } = useParams<{ id: string; checklistId: string }>();
  const [inspection, setInspection] = useState<Inspection | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [saveInfo, setSaveInfo] = useState<AnswerSaveResponse | null>(null);

  const loadInspection = useCallback(async () => {
    if (!id) return;
    try {
      setLoading(true);
      setError(null);
      const data = await getInspectionById(id);
      setInspection(data);
    } catch (err: unknown) {
      setError(getApiErrorMessage(err, 'Ошибка загрузки чек-листа'));
    } finally {
      setLoading(false);
    }
  }, [id]);

  useEffect(() => {
    loadInspection();
  }, [loadInspection]);

  if (loading) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', p: 4 }}>
        <CircularProgress />
      </Box>
    );
  }

  if (error && !inspection) {
    return (
      <Box sx={{ p: 4, textAlign: 'center' }}>
        <Alert severity="error" sx={{ mb: 2, textAlign: 'left' }}>
          {error}
        </Alert>
        <Button variant="contained" onClick={loadInspection} sx={{ mr: 1 }}>
          Повторить
        </Button>
        <Button onClick={() => navigate(id ? `/inspections/${id}` : '/inspections')}>
          К инспекции
        </Button>
      </Box>
    );
  }

  if (!inspection) {
    return (
      <Box sx={{ p: 4, textAlign: 'center' }}>
        <Typography variant="h5" color="text.secondary">
          Инспекция не найдена
        </Typography>
        <Button sx={{ mt: 2 }} onClick={() => navigate('/inspections')}>
          Вернуться к списку
        </Button>
      </Box>
    );
  }

  const checklists = inspection.checklists || [];
  const checklist = checklists.find((icl) => icl.id === checklistId);

  if (!checklist) {
    return (
      <Box sx={{ p: 4, textAlign: 'center' }}>
        <Typography variant="h5" color="text.secondary">
          Чек-лист не найден
        </Typography>
        <Button sx={{ mt: 2 }} onClick={() => navigate(`/inspections/${inspection.id}`)}>
          Вернуться к инспекции
        </Button>
      </Box>
    );
  }

  const checklistName =
    checklist.checklist_name ||
    checklistTypeLabel(
      checklist.checklist_type_code || checklist.checklist_type || ''
    ) ||
    'Чек-лист';

  const inspectionNo = inspection.inspection_no || '';
  const departmentText =
    inspection.department_path && inspection.department_path.length > 0
      ? inspection.department_path.join(' / ')
      : inspection.department_name || '';

  const handleSaveComplete = async (response: AnswerSaveResponse) => {
    setSaveInfo(response);
    await Promise.all([
      queryClient.invalidateQueries({ queryKey: ['inspections'] }),
      queryClient.invalidateQueries({ queryKey: ['dashboard'] }),
    ]);
  };

  return (
    <Box>
      <PageHeader
        icon={<FactCheckIcon sx={{ fontSize: 32 }} />}
        title={checklistName}
        subtitleLines={[
          inspectionNo ? `Инспекция ${inspectionNo}` : 'Инспекция',
          inspection.enterprise_name || '—',
          departmentText || null,
          inspection.workplace || null,
        ].filter((line): line is string => Boolean(line))}
        backText="К инспекции"
        onBack={() => navigate(`/inspections/${inspection.id}`)}
      />

      {saveInfo && (
        <Alert
          severity="info"
          sx={{ mb: 2 }}
          onClose={() => setSaveInfo(null)}
        >
          Сохранено: балл {saveInfo.score}%, нарушения {saveInfo.violations_count},
          отвечено {saveInfo.answered_count}/{saveInfo.total_count}
        </Alert>
      )}

      <Paper
        sx={{
          borderRadius: 3,
          overflow: 'hidden',
          boxShadow: '0 2px 20px rgba(0,0,0,0.08)',
        }}
      >
        {inspection.status === 'draft' ? (
          <Box sx={{ p: 4, textAlign: 'center' }}>
            <Typography color="text.secondary">
              Чек-листы будут доступны после начала инспекции
            </Typography>
          </Box>
        ) : (
          <ChecklistFiller
            inspectionId={inspection.id}
            checklistId={checklist.id}
            onSaveComplete={handleSaveComplete}
            inspectionStatus={inspection.status}
            readOnly={inspection.status !== 'in_progress'}
          />
        )}
      </Paper>
    </Box>
  );
}
