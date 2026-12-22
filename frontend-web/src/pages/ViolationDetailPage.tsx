import { useCallback, useEffect, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  Card,
  CardContent,
  Chip,
  CircularProgress,
  Divider,
  Grid,
  Paper,
  Typography,
} from '@mui/material';
import { WarningAmber as WarningAmberIcon } from '@mui/icons-material';
import { useNavigate, useParams } from 'react-router-dom';
import { getInspectionById } from '@/api/inspections';
import { getApiErrorMessage } from '@/api/client';
import type {
  Inspection,
  InspectionChecklist,
  InspectionItemAnswer,
} from '@/types/inspection';
import PageHeader from '@/components/PageHeader';
import PhotoThumbnails from '@/components/PhotoThumbnails';
import { checklistTypeLabel } from '@/utils/checklistTypeLabel';

function formatDate(value?: string | null): string {
  if (!value) return '—';
  const d = new Date(value);
  return Number.isNaN(d.getTime()) ? value : d.toLocaleDateString('ru-RU');
}

function InfoRow({ label, value }: { label: string; value: string }) {
  return (
    <Box sx={{ display: 'flex', flexDirection: 'column', gap: 0.25 }}>
      <Typography
        variant="caption"
        sx={{
          color: 'text.secondary',
          fontWeight: 600,
          letterSpacing: '0.03em',
          textTransform: 'uppercase',
        }}
      >
        {label}
      </Typography>
      <Typography variant="body2" sx={{ fontWeight: 500 }}>
        {value}
      </Typography>
    </Box>
  );
}

export default function ViolationDetailPage() {
  const navigate = useNavigate();
  const { id, answerId } = useParams<{ id: string; answerId: string }>();
  const [inspection, setInspection] = useState<Inspection | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadInspection = useCallback(async () => {
    if (!id) return;
    try {
      setLoading(true);
      setError(null);
      const data = await getInspectionById(id);
      setInspection(data);
    } catch (err: unknown) {
      setError(getApiErrorMessage(err, 'Ошибка загрузки нарушения'));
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

  const checklists: InspectionChecklist[] = inspection.checklists || [];
  let foundChecklist: InspectionChecklist | undefined;
  let foundAnswer: InspectionItemAnswer | undefined;
  for (const icl of checklists) {
    const a = (icl.answers || []).find(
      (ans) => ans.id === answerId && ans.status === 'fail'
    );
    if (a) {
      foundChecklist = icl;
      foundAnswer = a;
      break;
    }
  }

  if (!foundChecklist || !foundAnswer) {
    return (
      <Box sx={{ p: 4, textAlign: 'center' }}>
        <Typography variant="h5" color="text.secondary">
          Нарушение не найдено
        </Typography>
        <Button sx={{ mt: 2 }} onClick={() => navigate(`/inspections/${inspection.id}`)}>
          Вернуться к инспекции
        </Button>
      </Box>
    );
  }

  const answer = foundAnswer;
  const checklistName =
    foundChecklist.checklist_name ||
    checklistTypeLabel(
      foundChecklist.checklist_type_code || foundChecklist.checklist_type || ''
    ) ||
    'Чек-лист';

  const inspectionNo = inspection.inspection_no || '';
  const inspectionDate = formatDate(inspection.started_at || inspection.created_at);
  const departmentText =
    inspection.department_path && inspection.department_path.length > 0
      ? inspection.department_path.join(' / ')
      : inspection.department_name || '—';

  const description = (answer.comment || '').trim();
  const question = (answer.question || '').trim();
  const normativeRefs = answer.normative_refs || [];
  const photos = answer.photos || [];
  const flags = answer.flags;

  return (
    <Box>
      <PageHeader
        icon={<WarningAmberIcon sx={{ fontSize: 32 }} />}
        title="Нарушение"
        subtitleLines={[
          inspectionNo ? `Инспекция ${inspectionNo}` : 'Инспекция',
          inspection.enterprise_name || '—',
          departmentText !== '—' ? departmentText : null,
          inspection.workplace || null,
        ].filter((line): line is string => Boolean(line))}
        backText="К инспекции"
        onBack={() => navigate(`/inspections/${inspection.id}`)}
      />

      <Box sx={{ display: 'flex', gap: 1, flexWrap: 'wrap', mb: 3 }}>
        {flags?.stop_work && (
          <Chip label="Остановка работ" color="error" />
        )}
        {flags?.gross_violation && (
          <Chip label="Грубое нарушение" color="error" variant="outlined" />
        )}
        <Chip label={checklistName} variant="outlined" />
      </Box>

      <Grid container spacing={3}>
        <Grid item xs={12} md={8}>
          <Paper
            sx={{
              borderRadius: 3,
              overflow: 'hidden',
              boxShadow: '0 2px 20px rgba(0,0,0,0.08)',
              mb: 3,
            }}
          >
            <Box sx={{ px: 2, py: 2 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Описание нарушения
              </Typography>
            </Box>
            <Divider />
            <Box sx={{ p: 2 }}>
              <Typography
                variant="body1"
                sx={{
                  fontWeight: description ? 600 : 400,
                  color: description ? 'text.primary' : 'text.secondary',
                  whiteSpace: 'pre-wrap',
                }}
              >
                {description || question || 'Описание не указано'}
              </Typography>
            </Box>
          </Paper>

          {question && (
            <Paper
              sx={{
                borderRadius: 3,
                overflow: 'hidden',
                boxShadow: '0 2px 20px rgba(0,0,0,0.08)',
                mb: 3,
              }}
            >
              <Box sx={{ px: 2, py: 2 }}>
                <Typography variant="h6" sx={{ fontWeight: 600 }}>
                  Пункт чек-листа
                </Typography>
              </Box>
              <Divider />
              <Box sx={{ p: 2 }}>
                <Typography variant="body2" sx={{ fontWeight: 600, mb: 0.5 }}>
                  {answer.item_number ? `Пункт ${answer.item_number}` : 'Пункт'}
                </Typography>
                <Typography variant="body1" sx={{ whiteSpace: 'pre-wrap' }}>
                  {question}
                </Typography>
              </Box>
            </Paper>
          )}

          <Paper
            sx={{
              borderRadius: 3,
              overflow: 'hidden',
              boxShadow: '0 2px 20px rgba(0,0,0,0.08)',
              mb: 3,
            }}
          >
            <Box sx={{ px: 2, py: 2 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Нарушенные требования
              </Typography>
            </Box>
            <Divider />
            <Box sx={{ p: 2 }}>
              {normativeRefs.length > 0 ? (
                <Box sx={{ display: 'flex', flexDirection: 'column', gap: 1.5 }}>
                  {normativeRefs.map((ref, idx) => (
                    <Box key={idx}>
                      <Typography variant="body2" sx={{ fontWeight: 600 }}>
                        {ref.normative_doc || 'Нормативный документ'}
                        {ref.normative_clause ? `, п. ${ref.normative_clause}` : ''}
                      </Typography>
                      {ref.normative_text && (
                        <Typography variant="body2" color="text.secondary" sx={{ mt: 0.25 }}>
                          {ref.normative_text}
                        </Typography>
                      )}
                    </Box>
                  ))}
                </Box>
              ) : (
                <Typography variant="body2" color="text.secondary">
                  Нормативные ссылки не указаны
                </Typography>
              )}
            </Box>
          </Paper>

          <Paper
            sx={{
              borderRadius: 3,
              overflow: 'hidden',
              boxShadow: '0 2px 20px rgba(0,0,0,0.08)',
            }}
          >
            <Box sx={{ px: 2, py: 2, display: 'flex', alignItems: 'center', gap: 1 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Фотографии
              </Typography>
              {photos.length > 0 && (
                <Chip label={photos.length} size="small" variant="outlined" />
              )}
            </Box>
            <Divider />
            <Box sx={{ p: 2 }}>
              {photos.length > 0 ? (
                <PhotoThumbnails photos={photos} size={132} />
              ) : (
                <Typography variant="body2" color="text.secondary">
                  Фотографии не приложены
                </Typography>
              )}
            </Box>
          </Paper>
        </Grid>

        <Grid item xs={12} md={4}>
          <Card sx={{ borderRadius: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
            <CardContent>
              <Typography variant="h6" sx={{ fontWeight: 600, mb: 2 }}>
                Инспекция
              </Typography>
              <Box sx={{ display: 'flex', flexDirection: 'column', gap: 1.5 }}>
                <InfoRow label="Номер" value={inspectionNo || '—'} />
                <InfoRow label="Предприятие" value={inspection.enterprise_name || '—'} />
                <InfoRow label="Подразделение" value={departmentText} />
                <InfoRow
                  label="Место производства работ"
                  value={inspection.workplace || '—'}
                />
                {inspection.contractor_organization_name && (
                  <InfoRow
                    label="Подрядная организация"
                    value={inspection.contractor_organization_name}
                  />
                )}
                <InfoRow label="Дата проведения" value={inspectionDate} />
                <InfoRow
                  label="Инспектор"
                  value={inspection.primary_inspector_name || '—'}
                />
                <InfoRow label="Чек-лист" value={checklistName} />
                {inspection.score != null && (
                  <InfoRow label="Оценка" value={`${inspection.score}%`} />
                )}
              </Box>
            </CardContent>
          </Card>
        </Grid>
      </Grid>
    </Box>
  );
}
