import { useState } from 'react';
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
  Stack,
} from '@mui/material';
import { ExpandMore as ExpandMoreIcon, Save as SaveIcon, CheckCircle, Warning } from '@mui/icons-material';
import { useNavigate, useParams } from 'react-router-dom';
import { mockInspections, inspectionStatusMap, severityMap } from '@/mock/inspection';
import { mockUsers } from '@/mock/user';
import StatusBadge from '@/components/StatusBadge';

const mockQuestions: Record<string, { question: string; category: string }[]> = {
  '1': [
    { question: 'Проверить состояние распределительных щитов', category: 'Оборудование' },
    { question: 'Проверить маркировку кабелей', category: 'Документация' },
    { question: 'Проверить заземление', category: 'Безопасность' },
    { question: 'Проверить аварийное освещение', category: 'Системы' },
    { question: 'Проверить огнетушители в помещении', category: 'Пожарная безопасность' },
  ],
  '2': [
    { question: 'Проверить систему пожаротушения', category: 'Пожарная безопасность' },
    { question: 'Проверить огнестойкие двери', category: 'Оборудование' },
    { question: 'Проверить эвакуационные выходы', category: 'Эвакуация' },
  ],
  '3': [
    { question: 'Наличие защитных масок', category: 'СИЗ' },
    { question: 'Наличие перчаток', category: 'СИЗ' },
    { question: 'Наличие защитных очков', category: 'СИЗ' },
  ],
};

export default function InspectionDetailPage() {
  const navigate = useNavigate();
  const { id } = useParams<{ id: string }>();
  const [expandedSection, setExpandedSection] = useState<string | null>(null);

  const inspection = mockInspections.find((i) => i.id === id);
  const inspector = inspection ? mockUsers.find((u) => u.id === inspection.inspector_id) : null;
  const questions = id ? mockQuestions[id] || [] : [];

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

  return (
    <Box>
      {/* Header */}
      <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 3 }}>
        <Box>
          <Typography variant="h5" sx={{ fontWeight: 600, mb: 1 }}>
            {inspection.title}
          </Typography>
          <Box sx={{ display: 'flex', gap: 2, alignItems: 'center', flexWrap: 'wrap' }}>
            <StatusBadge status={inspection.status} />
            <Chip label={statusInfo?.label} size="small" variant="outlined" />
            {inspector && (
              <Chip label={`Инспектор: ${inspector.full_name}`} size="small" />
            )}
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
                {new Date(inspection.scheduled_date).toLocaleDateString('ru-RU')}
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
                    inspection.score != null
                      ? inspection.score >= 85
                        ? 'success.main'
                        : inspection.score >= 60
                          ? 'warning.main'
                          : 'error.main'
                      : 'text.disabled',
                }}
              >
                {inspection.score != null ? `${inspection.score}%` : '—'}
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
                {inspection.violations_count}
              </Typography>
            </CardContent>
          </Card>
        </Grid>
      </Grid>

      <Grid container spacing={3}>
        {/* Questions / Answers */}
        <Grid item xs={12} md={8}>
          <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
            <Box sx={{ px: 2, py: 2 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Вопросы и ответы
              </Typography>
            </Box>
            <Divider />

            {questions.map((q, index) => (
              <Accordion
                key={index}
                expanded={expandedSection === `section-${index}`}
                onChange={() =>
                  setExpandedSection(expandedSection === `section-${index}` ? null : `section-${index}`)
                }
                sx={{ border: 'none', borderBottom: '1px solid #e0e0e0' }}
              >
                <AccordionSummary expandIcon={<ExpandMoreIcon />}>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                    <Typography variant="body2" sx={{ fontWeight: 500, flex: 1 }}>
                      {index + 1}. {q.question}
                    </Typography>
                    <Chip label={q.category} size="small" variant="outlined" />
                  </Box>
                </AccordionSummary>
                <AccordionDetails>
                  <TextField
                    fullWidth
                    multiline
                    rows={3}
                    placeholder="Введите ответ..."
                    variant="outlined"
                    size="small"
                  />
                </AccordionDetails>
              </Accordion>
            ))}

            {questions.length === 0 && (
              <Box sx={{ p: 4, textAlign: 'center' }}>
                <Typography color="text.secondary">Нет вопросов для этого чек-листа</Typography>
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
              {inspection.violations_count > 0 ? (
                Array.from({ length: inspection.violations_count }).map((_, i) => (
                  <Card key={i} variant="outlined" sx={{ borderRadius: 2 }}>
                    <CardContent sx={{ p: 2 }}>
                      <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 1 }}>
                        <Chip
                          label={`Серьёзность: ${severityMap['high']?.label}`}
                          size="small"
                          color="error"
                        />
                      </Box>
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
                  <CheckCircle color="success" sx={{ fontSize: 40, mb: 1 }} />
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
