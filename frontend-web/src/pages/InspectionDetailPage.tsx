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
  TextField,
  Button,
  Alert,
  CircularProgress,
} from '@mui/material';
import {
  Save as SaveIcon,
  Edit as EditIcon,
  CheckCircle as CheckCircleIcon,
  Visibility as VisibilityIcon,
  FactCheck as FactCheckIcon,
  Download as DownloadIcon,
} from '@mui/icons-material';
import { useNavigate, useParams } from 'react-router-dom';
import { useQueryClient } from '@tanstack/react-query';
import {
  getInspectionById,
  completeInspection,
  updateInspection,
  startInspection,
  downloadInspectionReport,
  type InspectionReportFormat,
} from '@/api/inspections';
import { getInspections } from '@/api/inspections';
import { getApiErrorMessage } from '@/api/client';
import type { Inspection, InspectionChecklist } from '@/types/inspection';
import StatusBadge from '@/components/StatusBadge';
import PhotoThumbnails from '@/components/PhotoThumbnails';
import PageHeader from '@/components/PageHeader';
import { useRefreshOnFocus } from '@/hooks/useRefreshOnFocus';
import { checklistTypeLabel } from '@/utils/checklistTypeLabel';

const workPermitTypeLabels: Record<string, string> = {
  repair: 'Ремонтные работы',
  hot_work: 'Огневые работы',
  gas_dangerous: 'Газоопасные работы',
  work_at_height: 'Работы на высоте',
  earth_work: 'Земляные работы',
  lifting: 'Погрузочно-разгрузочные работы',
  electrical: 'Электромонтажные работы',
  workspace: 'Рабочее место',
};

function formatPermitDate(value?: string | null): string {
  if (!value) return '—';
  const parts = value.slice(0, 10).split('-');
  if (parts.length !== 3) return value;
  return `${parts[2]}.${parts[1]}.${parts[0]}`;
}

export default function InspectionDetailPage() {
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { id } = useParams<{ id: string }>();
  const [inspection, setInspection] = useState<Inspection | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [saveLoading, setSaveLoading] = useState(false);
  const [reportLoading, setReportLoading] = useState<InspectionReportFormat | null>(null);
  const [editingWorkplace, setEditingWorkplace] = useState(false);
  const [workplaceValue, setWorkplaceValue] = useState('');

  const invalidateInspectionQueries = useCallback(async () => {
    await Promise.all([
      queryClient.invalidateQueries({ queryKey: ['inspections'] }),
      queryClient.invalidateQueries({ queryKey: ['dashboard'] }),
    ]);
  }, [queryClient]);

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
        const found = all.find((i: any) => i.id === id);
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

  useRefreshOnFocus(loadInspection);

  const handleDownloadReport = useCallback(
    async (format: InspectionReportFormat) => {
      if (!id) return;
      setReportLoading(format);
      setError(null);
      try {
        const { blob, filename } = await downloadInspectionReport(id, format);
        const url = URL.createObjectURL(blob);
        const link = document.createElement('a');
        link.href = url;
        link.download =
          filename ||
          `inspection-report-${inspection?.inspection_no || id}.${format}`;
        document.body.appendChild(link);
        link.click();
        link.remove();
        URL.revokeObjectURL(url);
      } catch (err: unknown) {
        setError(getApiErrorMessage(err, 'Не удалось скачать отчёт'));
      } finally {
        setReportLoading(null);
      }
    },
    [id, inspection?.inspection_no]
  );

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

  const checklists = (inspection as any).checklists || [];
  const inspectionNo = (inspection as any).inspection_no || '';
  const inspectionDate = inspection.started_at
    ? new Date(inspection.started_at).toLocaleDateString('ru-RU')
    : inspection.created_at
      ? new Date(inspection.created_at).toLocaleDateString('ru-RU')
      : '—';

  // Чек-лист заполнен, только если отвечены ВСЕ пункты шаблона.
  const answeredCountOf = (icl: InspectionChecklist) =>
    icl.answered_count ?? icl.answers?.length ?? 0;

  const isChecklistComplete = (icl: InspectionChecklist) => {
    const total = icl.total_items;
    if (typeof total === 'number') {
      return total > 0 && answeredCountOf(icl) >= total;
    }
    return (icl.answers?.length || 0) > 0;
  };

  const allChecklistsComplete =
    checklists.length > 0 && checklists.every(isChecklistComplete);

  const incompleteChecklists = checklists.filter(
    (icl: InspectionChecklist) => !isChecklistComplete(icl)
  );

  const unansweredCount = incompleteChecklists.reduce(
    (sum: number, icl: InspectionChecklist) => {
      const total = icl.total_items;
      return typeof total === 'number'
        ? sum + Math.max(total - answeredCountOf(icl), 0)
        : sum;
    },
    0
  );

  // Нарушения: ответ «Нет» и «Не применимо — Нет данных» (считается как «Нет»).
  // Комментарий к ответу — описание нарушения,
  // нормативная ссылка пункта чек-листа — что именно нарушено.
  const violations = checklists.flatMap((icl: any) =>
    (icl.answers || [])
      .filter(
        (a: any) =>
          a.status === 'fail' || (a.status === 'na' && a.na_subtype === 'no_data')
      )
      .map((a: any) => ({
        id: a.id,
        status: a.status,
        na_subtype: a.na_subtype || null,
        question: a.question || '',
        item_number: a.item_number || '',
        description: (a.comment || '').trim(),
        normative_refs: a.normative_refs || [],
        flags: a.flags || null,
        photos: a.photos || [],
        checklist_name: icl.checklist_name || '',
      }))
  );

  const hasStopWork = violations.some((v: any) => v.flags?.stop_work);
  const hasGrossViolation = violations.some((v: any) => v.flags?.gross_violation);

  const handleSave = async () => {
    setSaveLoading(true);
    try {
      await loadInspection();
    } catch {
      // Ignore
    } finally {
      setSaveLoading(false);
    }
  };

  const handleEditWorkplace = () => {
    setWorkplaceValue((inspection as any).workplace || '');
    setEditingWorkplace(true);
  };

  const handleSaveWorkplace = async () => {
    if (!inspection) return;
    setSaveLoading(true);
    try {
      await updateInspection(inspection.id, { workplace: workplaceValue || undefined });
      setEditingWorkplace(false);
      await loadInspection();
      await invalidateInspectionQueries();
    } catch {
      // Ignore
    } finally {
      setSaveLoading(false);
    }
  };

  const handleCancelWorkplace = () => {
    setEditingWorkplace(false);
  };

  const handleComplete = async () => {
    if (!allChecklistsComplete) {
      const details = incompleteChecklists
        .map((icl: InspectionChecklist) => {
          const total = icl.total_items;
          const left =
            typeof total === 'number'
              ? ` (не отвечено ${Math.max(total - answeredCountOf(icl), 0)})`
              : '';
          return `${icl.checklist_name || 'Неизвестный чек-лист'}${left}`;
        })
        .join(', ');
      setError(
        `Не заполнены чек-листы: ${details}. Заполните все пункты перед завершением.`
      );
      return;
    }
    if (!window.confirm('Завершить инспекцию? Это действие нельзя отменить.')) return;
    setSaveLoading(true);
    try {
      await completeInspection(inspection.id);
      // Сбрасываем устаревший кэш списка/дашборда до перехода на страницу инспекций.
      await invalidateInspectionQueries();
      navigate('/inspections');
    } catch (err: unknown) {
      const status = (err as { response?: { status?: number } })?.response?.status;
      if (status === 409) {
        setError(
          getApiErrorMessage(
            err,
            'Инспекция уже изменена или не все условия завершения выполнены. Обновите данные.'
          )
        );
        await loadInspection();
      } else {
        setError(getApiErrorMessage(err, 'Ошибка завершения'));
      }
    } finally {
      setSaveLoading(false);
    }
  };

  const handleStartInspection = async () => {
    setSaveLoading(true);
    try {
      const updated = await startInspection(inspection.id);
      setInspection(updated);
      await invalidateInspectionQueries();
    } catch (err: unknown) {
      const status = (err as { response?: { status?: number } })?.response?.status;
      if (status === 409) {
        setError(
          getApiErrorMessage(err, 'Инспекция уже изменена. Обновите данные.')
        );
        await loadInspection();
      } else {
        setError(getApiErrorMessage(err, 'Ошибка начала инспекции'));
      }
    } finally {
      setSaveLoading(false);
    }
  };

  return (
    <Box>
      {error && (
        <Alert severity="error" sx={{ mb: 2 }} onClose={() => setError(null)}>
          {error}
        </Alert>
      )}
      {/* Header */}
      <PageHeader
        icon={<FactCheckIcon sx={{ fontSize: 32 }} />}
        title={inspectionNo || 'Без номера'}
        subtitleLines={[
          inspection.enterprise_name || '—',
          inspection.department_name ||
            (inspection.department_path && inspection.department_path.length > 0
              ? inspection.department_path.join(' / ')
              : '—'),
          inspection.workplace || '—',
          ...(inspection.contractor_organization_id
            ? [inspection.contractor_organization_name || '—']
            : []),
        ]}
        backText="Назад"
        onBack={() => navigate('/inspections')}
        action={
          <Box sx={{ display: 'flex', gap: 1 }}>
            {inspection.status === 'draft' && (
              <Button
                variant="contained"
                startIcon={<SaveIcon />}
                onClick={handleSave}
                disabled={saveLoading}
                sx={{
                  background: 'linear-gradient(135deg, rgba(255,255,255,0.25) 0%, rgba(255,255,255,0.05) 100%)',
                  color: '#fff',
                  border: '1px solid rgba(255,255,255,0.5)',
                  '&:hover': { bgcolor: 'rgba(255,255,255,0.15)' },
                }}
              >
                {saveLoading ? 'Сохранение...' : 'Сохранить'}
              </Button>
            )}
            {inspection.status === 'draft' && (
              <Button
                variant="contained"
                startIcon={<CheckCircleIcon />}
                onClick={handleStartInspection}
                disabled={saveLoading}
                sx={{
                  background: 'linear-gradient(135deg, #f9a825 0%, #f57f17 100%)',
                  boxShadow: '0 6px 16px rgba(245, 127, 23, 0.35)',
                }}
              >
                Начать инспекцию
              </Button>
            )}
            {inspection.status === 'in_progress' && (
              <Button
                variant="contained"
                startIcon={<CheckCircleIcon />}
                onClick={handleComplete}
                disabled={saveLoading || !allChecklistsComplete}
                sx={{
                  background: 'linear-gradient(135deg, #2e7d32 0%, #1b5e20 100%)',
                  boxShadow: '0 6px 16px rgba(46, 125, 50, 0.35)',
                }}
              >
                {saveLoading ? 'Завершение...' : 'Завершить инспекцию'}
              </Button>
            )}
            {['completed', 'archived'].includes(inspection.status) && (
              <>
                <Button
                  variant="contained"
                  startIcon={
                    reportLoading === 'pdf' ? (
                      <CircularProgress size={18} sx={{ color: '#fff' }} />
                    ) : (
                      <DownloadIcon />
                    )
                  }
                  onClick={() => handleDownloadReport('pdf')}
                  disabled={reportLoading !== null}
                  sx={{
                    background: 'linear-gradient(135deg, rgba(255,255,255,0.25) 0%, rgba(255,255,255,0.05) 100%)',
                    color: '#fff',
                    border: '1px solid rgba(255,255,255,0.5)',
                    '&:hover': { bgcolor: 'rgba(255,255,255,0.15)' },
                  }}
                >
                  {reportLoading === 'pdf' ? 'Формирование...' : 'Скачать PDF'}
                </Button>
                <Button
                  variant="outlined"
                  startIcon={
                    reportLoading === 'docx' ? (
                      <CircularProgress size={18} sx={{ color: '#fff' }} />
                    ) : (
                      <DownloadIcon />
                    )
                  }
                  onClick={() => handleDownloadReport('docx')}
                  disabled={reportLoading !== null}
                  sx={{
                    color: '#fff',
                    borderColor: 'rgba(255,255,255,0.5)',
                    '&:hover': {
                      borderColor: '#fff',
                      bgcolor: 'rgba(255,255,255,0.12)',
                    },
                  }}
                >
                  {reportLoading === 'docx' ? 'Формирование...' : 'Скачать DOCX'}
                </Button>
              </>
            )}
          </Box>
        }
      />

      <Box sx={{ display: 'flex', gap: 2, alignItems: 'center', flexWrap: 'wrap', mb: 2 }}>
        <StatusBadge status={inspection.status} />
      </Box>

      {(inspection.department_path?.length ?? 0) > 0 && inspection.department_path && (
        <Box
          sx={{
            mb: 3,
            pl: 2,
            py: 1,
            borderLeft: '2px solid',
            borderColor: 'primary.main',
            display: 'flex',
            flexDirection: 'column',
            gap: 0.75,
          }}
        >
          {inspection.department_path.map((name, idx) => (
            <Box key={`${name}-${idx}`} sx={{ display: 'flex', alignItems: 'baseline', gap: 1 }}>
              <Typography
                variant="caption"
                sx={{ color: 'text.secondary', fontWeight: 600, letterSpacing: '0.04em', textTransform: 'uppercase', minWidth: 180 }}
              >
                {idx === 0 ? 'Подразделение' : 'Дочернее подразделение'}
              </Typography>
              <Typography variant="body1" sx={{ fontWeight: 600, lineHeight: 1.3 }}>
                {name}
              </Typography>
            </Box>
          ))}
        </Box>
      )}

      {inspection.status === 'in_progress' && !allChecklistsComplete && (
        <Alert severity="warning" sx={{ mb: 3 }}>
          Необходимо ответить на все вопросы:{' '}
          {unansweredCount > 0
            ? `не отвечено ${unansweredCount}`
            : 'есть незаполненные чек-листы'}
          {incompleteChecklists.length > 0 && (
            <>
              {' — '}
              {incompleteChecklists
                .map((icl: InspectionChecklist) => {
                  const total = icl.total_items;
                  const answered = answeredCountOf(icl);
                  return typeof total === 'number'
                    ? `${icl.checklist_name || 'Чек-лист'}: ${answered}/${total}`
                    : icl.checklist_name || 'Чек-лист';
                })
                .join(', ')}
            </>
          )}
        </Alert>
      )}

      {/* Предупреждение об остановке работ / грубом нарушении */}
      {(hasStopWork || hasGrossViolation) && (
        <Alert severity="error" sx={{ mb: 3, fontWeight: 600 }}>
          {hasStopWork && '⚠ Внимание! Зафиксировано нарушение, требующее остановки работ.'}
          {hasStopWork && hasGrossViolation && ' '}
          {hasGrossViolation && '⚠ Зафиксировано грубое нарушение.'}
        </Alert>
      )}

      {/* Summary Cards */}
      <Grid container spacing={2} sx={{ mb: 3 }}>
        <Grid item xs={12} sm={4}>
          <Card sx={{ borderRadius: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
            <CardContent>
              <Typography variant="body2" color="text.secondary">
                Место производства работ
              </Typography>
              {editingWorkplace ? (
                <Box>
                  <TextField
                    fullWidth
                    size="small"
                    value={workplaceValue}
                    onChange={(e) => setWorkplaceValue(e.target.value)}
                    multiline
                    maxRows={3}
                    autoFocus
                    sx={{ mt: 0.5 }}
                  />
                  <Box sx={{ display: 'flex', gap: 1, mt: 1 }}>
                    <Button size="small" variant="contained" onClick={handleSaveWorkplace}>
                      Сохранить
                    </Button>
                    <Button size="small" variant="outlined" onClick={handleCancelWorkplace}>
                      Отмена
                    </Button>
                  </Box>
                </Box>
              ) : (
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                  <Typography variant="h6" sx={{ fontWeight: 600, flex: 1 }}>
                    {(inspection as any).workplace || '—'}
                  </Typography>
                  {inspection.status === 'draft' && (
                    <EditIcon
                      fontSize="small"
                      sx={{ cursor: 'pointer', color: 'text.secondary' }}
                      onClick={handleEditWorkplace}
                    />
                  )}
                </Box>
              )}
            </CardContent>
          </Card>
        </Grid>
        <Grid item xs={12} sm={4}>
          <Card sx={{ borderRadius: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
            <CardContent>
              <Typography variant="body2" color="text.secondary">
                Дата проведения
              </Typography>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                {inspectionDate}
              </Typography>
            </CardContent>
          </Card>
        </Grid>
        <Grid item xs={12} sm={4}>
          <Card sx={{ borderRadius: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
            <CardContent>
              <Typography variant="body2" color="text.secondary">
                Оценка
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
          <Card sx={{ borderRadius: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
            <CardContent>
              <Typography variant="body2" color="text.secondary">
                Нарушения
              </Typography>
              <Typography variant="h6" sx={{ fontWeight: 600, color: 'error.main' }}>
                {inspection.violations_count || 0}
              </Typography>
            </CardContent>
          </Card>
        </Grid>
        <Grid item xs={12} sm={4}>
          <Card sx={{ borderRadius: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
            <CardContent>
              <Typography variant="body2" color="text.secondary">
                Инспектор
              </Typography>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                {inspection.primary_inspector_name || '—'}
              </Typography>
            </CardContent>
          </Card>
        </Grid>
      </Grid>

      {/* Наряды-допуски */}
      {Array.isArray(inspection.work_permits) && inspection.work_permits.length > 0 && (
        <Paper
          sx={{
            mb: 3,
            borderRadius: 3,
            overflow: 'hidden',
            boxShadow: '0 2px 20px rgba(0,0,0,0.08)',
          }}
        >
          <Box sx={{ px: 2, py: 2 }}>
            <Typography variant="h6" sx={{ fontWeight: 600 }}>
              Наряды-допуски
            </Typography>
          </Box>
          <Divider />
          <Box
            sx={{
              p: 2,
              display: 'grid',
              gridTemplateColumns: { xs: '1fr', md: 'repeat(2, 1fr)' },
              gap: 1.5,
            }}
          >
            {inspection.work_permits.map((permit) => (
              <Card
                key={permit.id || permit.checklist_type_code}
                variant="outlined"
                sx={{
                  borderRadius: 2,
                  borderColor: permit.is_absent ? '#f0d9a0' : undefined,
                  bgcolor: permit.is_absent ? '#fffaf0' : undefined,
                }}
              >
                <CardContent sx={{ p: 2, '&:last-child': { pb: 2 } }}>
                  <Box
                    sx={{
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'space-between',
                      gap: 1,
                      mb: 1,
                      flexWrap: 'wrap',
                    }}
                  >
                    <Typography variant="body2" sx={{ fontWeight: 700 }}>
                      {workPermitTypeLabels[permit.checklist_type_code] ||
                        permit.checklist_type_code}
                    </Typography>
                    {permit.is_absent && (
                      <Chip
                        label="Наряд-допуск отсутствует"
                        size="small"
                        color="warning"
                      />
                    )}
                  </Box>
                  <Typography variant="body2" color="text.secondary">
                    Номер наряда-допуска:{' '}
                    <Box component="span" sx={{ color: 'text.primary', fontWeight: 600 }}>
                      {permit.permit_number || '—'}
                    </Box>
                  </Typography>
                  <Typography variant="body2" color="text.secondary" sx={{ mt: 0.5 }}>
                    Дата выдачи:{' '}
                    <Box component="span" sx={{ color: 'text.primary', fontWeight: 600 }}>
                      {formatPermitDate(permit.permit_issued_at)}
                    </Box>
                  </Typography>
                </CardContent>
              </Card>
            ))}
          </Box>
        </Paper>
      )}

      {/* Main Content */}
      <Grid container spacing={3}>
        <Grid item xs={12} md={4} sx={{ order: { xs: 2, md: 2 } }}>
          <Paper sx={{ borderRadius: 3, overflow: 'hidden', boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
            <Box sx={{ px: 2, py: 2 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Чек-листы инспекции
              </Typography>
            </Box>
            <Divider />

            {inspection.status === 'draft' ? (
              <Box sx={{ p: 4, textAlign: 'center' }}>
                <Typography color="text.secondary">
                  Чек-листы будут доступны после начала инспекции
                </Typography>
              </Box>
            ) : (
              <>
                {checklists.map((icl: InspectionChecklist, clIndex: number) => {
                  const clAnswers = icl.answers || [];
                  const passCount = clAnswers.filter((a: any) => a.status === 'pass').length;
                  const failCount = clAnswers.filter((a: any) => a.status === 'fail').length;
                  const naCount = clAnswers.filter((a: any) => a.status === 'na').length;
                  const compactChipSx = {
                    height: 20,
                    fontSize: '0.7rem',
                    fontWeight: 600,
                    '& .MuiChip-label': { px: 0.75 },
                  };
                  const checklistName =
                    icl.checklist_name ||
                    checklistTypeLabel(
                      icl.checklist_type_code || icl.checklist_type || ''
                    ) ||
                    `Чек-лист ${clIndex + 1}`;
                  return (
                    <Box
                      key={icl.id}
                      sx={{
                        px: 2,
                        py: 1.75,
                        borderBottom: '1px solid #e0e0e0',
                        display: 'flex',
                        flexDirection: { xs: 'column', sm: 'row' },
                        alignItems: { sm: 'center' },
                        gap: 1.5,
                      }}
                    >
                      <Box sx={{ flex: 1, minWidth: 0 }}>
                        <Typography variant="body2" sx={{ fontWeight: 600 }}>
                          {checklistName}
                        </Typography>
                        <Box
                          sx={{
                            display: 'flex',
                            alignItems: 'center',
                            gap: 1,
                            flexWrap: 'wrap',
                            mt: 0.5,
                          }}
                        >
                          <Typography
                            variant="body2"
                            color="text.secondary"
                            sx={{ whiteSpace: 'nowrap' }}
                          >
                            {typeof icl.total_items === 'number'
                              ? `${answeredCountOf(icl)}/${icl.total_items} ответов`
                              : `${icl.answers?.length || 0} ответов`}
                          </Typography>
                          {clAnswers.length > 0 && (
                            <Box sx={{ display: 'flex', gap: 0.5, flexWrap: 'wrap' }}>
                              <Chip
                                label={`ДА ${passCount}`}
                                size="small"
                                color="success"
                                variant="outlined"
                                sx={compactChipSx}
                              />
                              <Chip
                                label={`НЕТ ${failCount}`}
                                size="small"
                                color="error"
                                variant="outlined"
                                sx={compactChipSx}
                              />
                              <Chip
                                label={`Н/П ${naCount}`}
                                size="small"
                                variant="outlined"
                                sx={compactChipSx}
                              />
                            </Box>
                          )}
                        </Box>
                      </Box>
                      {inspection.status === 'in_progress' && (
                        <Button
                          variant="contained"
                          size="small"
                          startIcon={<EditIcon />}
                          onClick={() =>
                            navigate(`/inspections/${inspection.id}/checklists/${icl.id}`)
                          }
                          sx={{ whiteSpace: 'nowrap' }}
                        >
                          Заполнить чек-лист
                        </Button>
                      )}
                      {['completed', 'archived'].includes(inspection.status) && (
                        <Button
                          variant="outlined"
                          size="small"
                          startIcon={<VisibilityIcon />}
                          onClick={() =>
                            navigate(`/inspections/${inspection.id}/checklists/${icl.id}`)
                          }
                          sx={{ whiteSpace: 'nowrap' }}
                        >
                          Просмотреть чек-лист
                        </Button>
                      )}
                    </Box>
                  );
                })}

                {checklists.length === 0 && (
                  <Box sx={{ p: 4, textAlign: 'center' }}>
                    <Typography color="text.secondary">Нет данных по чек-листам</Typography>
                  </Box>
                )}
              </>
            )}
          </Paper>
        </Grid>

        {/* Violations */}
        <Grid item xs={12} md={8} sx={{ order: { xs: 1, md: 1 } }}>
          <Paper sx={{ borderRadius: 3, overflow: 'hidden', boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
            <Box sx={{ px: 2, py: 2 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Нарушения
              </Typography>
            </Box>
            <Divider />
            <Box sx={{ p: 2, display: 'flex', flexDirection: 'column', gap: 1 }}>
              {violations.length > 0 ? (
                violations.map((v: any, i: number) => (
                  <Card
                    key={v.id || i}
                    variant="outlined"
                    onClick={() =>
                      v.id && navigate(`/inspections/${inspection.id}/violations/${v.id}`)
                    }
                    sx={{
                      borderRadius: 2,
                      cursor: v.id ? 'pointer' : 'default',
                      transition: 'border-color 0.2s, box-shadow 0.2s',
                      '&:hover': v.id
                        ? {
                            borderColor: 'primary.main',
                            boxShadow: '0 4px 14px rgba(0,0,0,0.10)',
                          }
                        : undefined,
                    }}
                  >
                    <CardContent sx={{ p: 2 }}>
                      <Box sx={{ display: 'flex', gap: 1, flexWrap: 'wrap', mb: 1 }}>
                        {v.flags?.stop_work && (
                          <Chip label="Остановка работ" size="small" color="error" />
                        )}
                        {v.flags?.gross_violation && (
                          <Chip label="Грубое нарушение" size="small" color="error" variant="outlined" />
                        )}
                        {v.status === 'na' && v.na_subtype === 'no_data' && (
                          <Chip
                            label="Не применимо — Нет данных"
                            size="small"
                            color="error"
                            variant="outlined"
                          />
                        )}
                        {v.checklist_name && (
                          <Chip label={v.checklist_name} size="small" variant="outlined" />
                        )}
                      </Box>
                      {/* Описание нарушения — комментарий к ответу «Нет» */}
                      <Typography variant="body2" sx={{ fontWeight: 600, mb: 0.5 }}>
                        {v.description || v.question || 'Нарушение'}
                      </Typography>
                      {/* Пункт чек-листа */}
                      {v.question && v.description && (
                        <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mb: 0.5 }}>
                          Пункт чек-листа: {v.item_number ? `${v.item_number}. ` : ''}{v.question}
                        </Typography>
                      )}
                      {/* Что именно нарушено — нормативные ссылки пункта */}
                      {v.normative_refs.length > 0 && (
                        <Box sx={{ mt: 0.5 }}>
                          <Typography variant="caption" color="text.secondary" sx={{ fontWeight: 600 }}>
                            Нарушено:
                          </Typography>
                          {v.normative_refs.map((ref: any, ri: number) => (
                            <Typography key={ri} variant="caption" color="text.secondary" sx={{ display: 'block' }}>
                              {ref.normative_doc}
                              {ref.normative_clause ? `, п. ${ref.normative_clause}` : ''}
                              {ref.normative_text ? ` — ${ref.normative_text}` : ''}
                            </Typography>
                          ))}
                        </Box>
                      )}
                      {/* Миниатюры фото к нарушению */}
                      {v.photos && v.photos.length > 0 && (
                        <Box sx={{ mt: 1 }}>
                          <PhotoThumbnails
                            photos={v.photos}
                            size={56}
                            maxVisible={4}
                            stopPropagation
                          />
                        </Box>
                      )}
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
