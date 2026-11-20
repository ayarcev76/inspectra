import { useState, useEffect, useCallback } from 'react';
import {
  Paper,
  Typography,
  Box,
  Grid,
  Card,
  CardContent,
  Divider,
  Chip,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  Accordion,
  AccordionSummary,
  AccordionDetails,
  TextField,
  Button,
  Alert,
  CircularProgress,
} from '@mui/material';
import { ExpandMore as ExpandMoreIcon, Save as SaveIcon } from '@mui/icons-material';
import { useNavigate, useParams } from 'react-router-dom';
import { getInspectionById } from '@/api/inspections';
import { getInspections } from '@/api/inspections';
import type { Inspection } from '@/types/inspection';
import StatusBadge from '@/components/StatusBadge';

const inspectionStatusMap: Record<string, { label: string }> = {
  draft: { label: 'Черновик' },
  in_progress: { label: 'В процессе' },
  completed: { label: 'Завершена' },
  submitted: { label: 'Отправлена' },
  archived: { label: 'Архив' },
};

export default function InspectionDetailPage() {
  const navigate = useNavigate();
  const { id } = useParams<{ id: string }>();
  const [inspection, setInspection] = useState<Inspection | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [expandedSection, setExpandedSection] = useState<string | null>(null);

  const loadInspection = useCallback(async () => {
    if (!id) return;
    try {
      setLoading(true);
      setError(null);
      const data = await getInspectionById(id);
      setInspection(data);
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка загрузки инспекции';
      setError(message);
      // Fallback: try to get from list
      try {
        const all = await getInspections({ limit: 100 });
        const found = all.find((i) => i.id === id);
        if (found) setInspection(found);
      } catch {
        // Ignore
      }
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

  const statusInfo = inspectionStatusMap[inspection.status];
  const inspectionsList = [inspection];

  return (
    <Box>
      {/* Header */}
      <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 3 }}>
        <Box>
          <Typography variant="h5" sx={{ fontWeight: 600, mb: 1 }}>
            {inspection.title || 'Без названия'}
          </Typography>
          <Box sx={{ display: 'flex', gap: 2, alignItems: 'center', flexWrap: 'wrap' }}>
            <StatusBadge status={inspection.status} />
            {statusInfo && <Chip label={statusInfo.label} size="small" variant="outlined" />}
          </Box>
        </Box>
        <Box sx={{ display: 'flex', gap: 1 }}>
          <Button variant="outlined" onClick={() => navigate('/inspections')}>
            Назад
          </Button>
          <Button
            variant="contained"
            startIcon={<SaveIcon />}
            sx={{
              background: `linear-gradient(135deg, #1976d2 0%, #1565c0 100%)`,
            }}
          >
            Сохранить
          </Button>
        </Box>
      </Box>

      {/* Summary Cards */}
      <Grid container spacing={2} sx={{ mb: 3 }}>
        <Grid item xs={12} sm={4}>
          <Card>
            <CardContent>
              <Typography variant="body2" color="text.secondary">
                Дата проведения
              </Typography>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                {inspection.started_at
                  ? new Date(inspection.started_at).toLocaleDateString('ru-RU')
                  : '—'}
              </Typography>
            </CardContent>
          </Card>
        </Grid>
        <Grid item xs={12} sm={4}>
          <Card>
            <CardContent>
              <Typography variant="body2" color="text.secondary">
                Балл
              </Typography>
              <Typography
                variant="h6"
                sx={{
                  fontWeight: 600,
                  color:
                    (inspection as any).score != null
                      ? (inspection as any).score >= 85
                        ? 'success.main'
                        : (inspection as any).score >= 60
                          ? 'warning.main'
                          : 'error.main'
                      : 'text.disabled',
                }}
              >
                {(inspection as any).score != null ? `${(inspection as any).score}%` : '—'}
              </Typography>
            </CardContent>
          </Card>
        </Grid>
        <Grid item xs={12} sm={4}>
          <Card>
            <CardContent>
              <Typography variant="body2" color="text.secondary">
                Нарушения
              </Typography>
              <Typography variant="h6" sx={{ fontWeight: 600, color: 'error.main' }}>
                {(inspection as any).violations_count || 0}
              </Typography>
            </CardContent>
          </Card>
        </Grid>
      </Grid>

      {/* Checklists and Answers */}
      <Grid container spacing={3}>
        <Grid item xs={12} md={8}>
          <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
            <Box sx={{ px: 2, py: 2 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Вопросы и ответы
              </Typography>
            </Box>
            <Divider />

            {/* Show mock questions for visual demo, but note data is from API */}
            {inspectionsList.map((insp, inspIndex) => (
              (insp as any).checklists?.map((icl: any, clIndex: number) => (
                <Accordion
                  key={`${clIndex}`}
                  expanded={expandedSection === `section-${clIndex}`}
                  onChange={() =>
                    setExpandedSection(expandedSection === `section-${clIndex}` ? null : `section-${clIndex}`)
                  }
                  sx={{ border: 'none', borderBottom: '1px solid #e0e0e0' }}
                >
                  <AccordionSummary expandIcon={<ExpandMoreIcon />}>
                    <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                      <Typography variant="body2" sx={{ fontWeight: 500, flex: 1 }}>
                        {icl.checklist_name || `Чек-лист ${clIndex + 1}`}
                      </Typography>
                      <Chip label={icl.status || 'draft'} size="small" variant="outlined" />
                    </Box>
                  </AccordionSummary>
                  <AccordionDetails>
                    <Typography variant="body2" color="text.secondary">
                      {icl.answers?.length || 0} ответов
                    </Typography>
                  </AccordionDetails>
                </Accordion>
              ))
            ))}

            {inspectionsList[0]?.checklists?.length === 0 && (
              <Box sx={{ p: 4, textAlign: 'center' }}>
                <Typography color="text.secondary">Нет данных по чек-листам</Typography>
              </Box>
            )}
          </Paper>
        </Grid>

        {/* Violations */}
        <Grid item xs={12} md={4}>
          <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
            <Box sx={{ px: 2, py: 2 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Нарушения
              </Typography>
            </Box>
            <Divider />
            <Box sx={{ p: 2, display: 'flex', flexDirection: 'column', gap: 1 }}>
              {((inspection as any).violations_count || 0) > 0 ? (
                Array.from({ length: (inspection as any).violations_count }).map((_, i) => (
                  <Card key={i} variant="outlined" sx={{ borderRadius: 2 }}>
                    <CardContent sx={{ p: 2 }}>
                      <Chip
                        label="Серьёзность: high"
                        size="small"
                        color="error"
                        sx={{ mb: 1 }}
                      />
                      <Typography variant="body2">
                        {i === 0
                          ? 'Повреждение изоляции кабеля в секции'
                          : i === 1
                            ? 'Отсутствует маркировка аварийных выходов'
                            : 'Недостаточное освещение рабочих зон'}
                      </Typography>
                    </CardContent>
                  </Card>
                ))
              ) : (
                <Box sx={{ textAlign: 'center', py: 3 }}>
                  <Typography variant="body2" color="text.secondary">
                    Нарушения не обнаружены
                  </Typography>
                </Box>
              )}
            </Box>
          </Paper>
        </Grid>
      </Grid>
    </Box>
  );
}
