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
  Accordion,
  AccordionSummary,
  AccordionDetails,
  TextField,
  Button,
  Alert,
  CircularProgress,
} from '@mui/material';
import {
  ExpandMore as ExpandMoreIcon,
  Save as SaveIcon,
  Edit as EditIcon,
  CheckCircle as CheckCircleIcon,
  Visibility as VisibilityIcon,
} from '@mui/icons-material';
import { useNavigate, useParams } from 'react-router-dom';
import { useQueryClient } from '@tanstack/react-query';
import { getInspectionById, completeInspection, updateInspection, startInspection } from '@/api/inspections';
import { getInspections } from '@/api/inspections';
import { getApiErrorMessage } from '@/api/client';
import type { Inspection, InspectionChecklist } from '@/types/inspection';
import type { AnswerSaveResponse } from '@/types/inspection';
import StatusBadge from '@/components/StatusBadge';
import ChecklistFiller from '@/components/ChecklistFiller';
import PhotoUploader from '@/components/PhotoUploader';
import { useRefreshOnFocus } from '@/hooks/useRefreshOnFocus';

const inspectionStatusMap: Record<string, { label: string }> = {
  draft: { label: 'Черновик' },
  in_progress: { label: 'В процессе' },
  completed: { label: 'Завершена' },
  submitted: { label: 'Отправлена' },
  archived: { label: 'Архив' },
};

export default function InspectionDetailPage() {
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const { id } = useParams<{ id: string }>();
  const [inspection, setInspection] = useState<Inspection | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [saveLoading, setSaveLoading] = useState(false);
  const [editingWorkplace, setEditingWorkplace] = useState(false);
  const [workplaceValue, setWorkplaceValue] = useState('');

  // Fill mode state
  const [fillMode, setFillMode] = useState(false);
  const [viewOnly, setViewOnly] = useState(false);
  const [activeChecklistId, setActiveChecklistId] = useState<string | null>(null);
  const [lastSaveResponse, setLastSaveResponse] = useState<AnswerSaveResponse | null>(null);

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

  // Реальные нарушения: каждый ответ «Нет» — это нарушение.
  // Комментарий к ответу — описание нарушения,
  // нормативная ссылка пункта чек-листа — что именно нарушено.
  const violations = checklists.flatMap((icl: any) =>
    (icl.answers || [])
      .filter((a: any) => a.status === 'fail')
      .map((a: any) => ({
        id: a.id,
        question: a.question || '',
        item_number: a.item_number || '',
        description: (a.comment || '').trim(),
        normative_refs: a.normative_refs || [],
        flags: a.flags || null,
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

  const handleFillChecklist = (checklistId: string) => {
    setActiveChecklistId(checklistId);
    setFillMode(true);
    setViewOnly(false);
    setLastSaveResponse(null);
  };

  const handleViewChecklist = (checklistId: string) => {
    setActiveChecklistId(checklistId);
    setFillMode(true);
    setViewOnly(true);
    setLastSaveResponse(null);
  };

  const handleSaveComplete = async (response: AnswerSaveResponse) => {
    setLastSaveResponse(response);
    // Exit fill mode and reload inspection with updated data
    setFillMode(false);
    setViewOnly(false);
    setActiveChecklistId(null);
    await loadInspection();
    await invalidateInspectionQueries();
  };

  const handleExitFillMode = async () => {
    setFillMode(false);
    setViewOnly(false);
    setActiveChecklistId(null);
    setLastSaveResponse(null);
    await loadInspection();
  };

  return (
    <Box>
      {error && (
        <Alert severity="error" sx={{ mb: 2 }} onClose={() => setError(null)}>
          {error}
        </Alert>
      )}
      {/* Header */}
      <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 3 }}>
        <Box>
          <Typography variant="h5" sx={{ fontWeight: 600, mb: 1 }}>
            {inspectionNo || 'Без номера'}
          </Typography>
          <Box sx={{ display: 'flex', gap: 2, alignItems: 'center', flexWrap: 'wrap' }}>
            <StatusBadge status={inspection.status} />
            {statusInfo && <Chip label={statusInfo.label} size="small" variant="outlined" />}
          </Box>
          {(inspection.enterprise_name || (inspection.department_path?.length ?? 0) > 0) && (
            <Box
              sx={{
                mt: 2,
                pl: 2,
                py: 0.5,
                borderLeft: '2px solid',
                borderColor: 'primary.main',
                display: 'flex',
                flexDirection: 'column',
                gap: 0.75,
              }}
            >
              {inspection.enterprise_name && (
                <Box
                  sx={{
                    display: 'grid',
                    gridTemplateColumns: { xs: '1fr', sm: '180px 1fr' },
                    columnGap: 2,
                    rowGap: 0.25,
                    alignItems: 'baseline',
                  }}
                >
                  <Typography
                    variant="caption"
                    sx={{
                      color: 'text.secondary',
                      fontWeight: 600,
                      letterSpacing: '0.04em',
                      textTransform: 'uppercase',
                    }}
                  >
                    Предприятие
                  </Typography>
                  <Typography variant="body1" sx={{ fontWeight: 600, lineHeight: 1.3 }}>
                    {inspection.enterprise_name}
                  </Typography>
                </Box>
              )}
              {(inspection.department_path || []).map((name, idx, arr) => (
                <Box
                  key={`${name}-${idx}`}
                  sx={{
                    display: 'grid',
                    gridTemplateColumns: { xs: '1fr', sm: '180px 1fr' },
                    columnGap: 2,
                    rowGap: 0.25,
                    alignItems: 'baseline',
                  }}
                >
                  <Typography
                    variant="caption"
                    sx={{
                      color: 'text.secondary',
                      fontWeight: 600,
                      letterSpacing: '0.04em',
                      textTransform: 'uppercase',
                    }}
                  >
                    {idx === 0 ? 'Подразделение' : 'Дочернее подразделение'}
                  </Typography>
                  <Typography
                    variant="body1"
                    sx={{ fontWeight: idx === arr.length - 1 ? 600 : 400, lineHeight: 1.3 }}
                  >
                    {name}
                  </Typography>
                </Box>
              ))}
            </Box>
          )}
        </Box>
        <Box sx={{ display: 'flex', gap: 1 }}>
          <Button variant="outlined" onClick={async () => { await loadInspection(); navigate('/inspections'); }}>
            Назад
          </Button>
          {inspection.status === 'draft' && (
            <Button
              variant="contained"
              startIcon={<SaveIcon />}
              onClick={handleSave}
              disabled={saveLoading}
              sx={{
                background: `linear-gradient(135deg, #1976d2 0%, #1565c0 100%)`,
              }}
            >
              {saveLoading ? 'Сохранение...' : 'Сохранить'}
            </Button>
          )}
          {inspection.status === 'draft' && !fillMode && (
            <Button
              variant="contained"
              startIcon={<CheckCircleIcon />}
              onClick={handleStartInspection}
              disabled={saveLoading}
              sx={{
                background: `linear-gradient(135deg, #f9a825 0%, #f57f17 100%)`,
              }}
            >
              Начать инспекцию
            </Button>
          )}
          {inspection.status === 'in_progress' && !fillMode && (
            <Button
              variant="contained"
              startIcon={<CheckCircleIcon />}
              onClick={handleComplete}
              disabled={saveLoading || !allChecklistsComplete}
              sx={{
                background: `linear-gradient(135deg, #2e7d32 0%, #1b5e20 100%)`,
              }}
            >
              {saveLoading ? 'Завершение...' : 'Завершить инспекцию'}
            </Button>
          )}
        </Box>
      </Box>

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
          <Card>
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
          <Card>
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
          <Card>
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
          <Card>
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
      </Grid>

      {/* Main Content */}
      <Grid container spacing={3}>
        <Grid item xs={12} md={8}>
          <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
            <Box sx={{ px: 2, py: 2, display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                {inspectionNo ? `Инспекция ${inspectionNo}` : 'Заполнение чек-листа'}
              </Typography>
              {fillMode && (
                <Button size="small" onClick={handleExitFillMode}>
                  Выйти
                </Button>
              )}
            </Box>
            <Divider />

            {fillMode && activeChecklistId ? (
              <ChecklistFiller
                inspectionId={inspection.id}
                checklistId={activeChecklistId}
                onSaveComplete={handleSaveComplete}
                inspectionStatus={inspection.status}
                readOnly={viewOnly || inspection.status !== 'in_progress'}
              />
            ) : (
              <>
                {/* Show checklists as accordions */}
                {checklists.map((icl: InspectionChecklist, clIndex: number) => (
                  <Accordion
                    key={icl.id}
                    sx={{ border: 'none', borderBottom: '1px solid #e0e0e0' }}
                  >
                    <AccordionSummary expandIcon={<ExpandMoreIcon />}>
                      <Box
                        sx={{
                          display: 'flex',
                          alignItems: 'center',
                          gap: 1,
                          flex: 1,
                        }}
                      >
                        <Typography variant="body2" sx={{ fontWeight: 500, flex: 1 }}>
                          {icl.checklist_name || `Чек-лист ${clIndex + 1}`}
                        </Typography>
                        <Typography variant="body2" color="text.secondary">
                          {typeof icl.total_items === 'number'
                            ? `${answeredCountOf(icl)}/${icl.total_items} ответов`
                            : `${icl.answers?.length || 0} ответов`}
                        </Typography>
                      </Box>
                    </AccordionSummary>
                    <AccordionDetails>
                      {/* Show answer summary */}
                      {icl.answers && icl.answers.length > 0 ? (
                        <Box sx={{ display: 'flex', gap: 1, flexWrap: 'wrap', mb: 2 }}>
                          <Chip
                            label={`ДА: ${icl.answers.filter((a: any) => a.status === 'pass').length}`}
                            size="small"
                            color="success"
                            variant="outlined"
                          />
                          <Chip
                            label={`НЕТ: ${icl.answers.filter((a: any) => a.status === 'fail').length}`}
                            size="small"
                            color="error"
                            variant="outlined"
                          />
                          <Chip
                            label={`Н/П: ${icl.answers.filter((a: any) => a.status === 'na').length}`}
                            size="small"
                            variant="outlined"
                          />
                        </Box>
                      ) : (
                        <Typography variant="body2" color="text.secondary" sx={{ mb: 2 }}>
                          Нет ответов
                        </Typography>
                      )}

                      {/* Fill button */}
                      {inspection.status === 'in_progress' && (
                        <Button
                          variant="contained"
                          startIcon={<EditIcon />}
                          onClick={() => handleFillChecklist(icl.id)}
                          fullWidth
                          sx={{ mt: 1 }}
                        >
                          Заполнить чек-лист
                        </Button>
                      )}
                      {['completed', 'submitted', 'archived'].includes(inspection.status) && (
                        <Button
                          variant="outlined"
                          startIcon={<VisibilityIcon />}
                          onClick={() => handleViewChecklist(icl.id)}
                          fullWidth
                          sx={{ mt: 1 }}
                        >
                          Просмотреть чек-лист
                        </Button>
                      )}
                      {inspection.status === 'draft' && (
                        <Typography variant="body2" color="text.disabled" sx={{ mt: 1, textAlign: 'center' }}>
                          Начните инспекцию для заполнения чек-листов
                        </Typography>
                      )}
                    </AccordionDetails>
                  </Accordion>
                ))}

                {checklists.length === 0 && (
                  <Box sx={{ p: 4, textAlign: 'center' }}>
                    <Typography color="text.secondary">Нет данных по чек-листам</Typography>
                  </Box>
                )}
              </>
            )}
          </Paper>
        </Grid>

        {/* Violations sidebar */}
        <Grid item xs={12} md={4}>
          <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
            <Box sx={{ px: 2, py: 2 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Нарушения
              </Typography>
            </Box>
            <Divider />
            <Box sx={{ p: 2, display: 'flex', flexDirection: 'column', gap: 1 }}>
              {violations.length > 0 ? (
                violations.map((v: any, i: number) => (
                  <Card key={v.id || i} variant="outlined" sx={{ borderRadius: 2 }}>
                    <CardContent sx={{ p: 2 }}>
                      <Box sx={{ display: 'flex', gap: 1, flexWrap: 'wrap', mb: 1 }}>
                        {v.flags?.stop_work && (
                          <Chip label="Остановка работ" size="small" color="error" />
                        )}
                        {v.flags?.gross_violation && (
                          <Chip label="Грубое нарушение" size="small" color="error" variant="outlined" />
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
                      {/* Фото к нарушению (только для чтения) */}
                      {v.photos && v.photos.length > 0 && (
                        <PhotoUploader answerId={v.id} readOnly />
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

      {/* Last save response toast */}
      {lastSaveResponse && (
        <Alert
          severity="info"
          sx={{ mt: 2 }}
          onClose={() => setLastSaveResponse(null)}
        >
          Сохранено: балл {lastSaveResponse.score}%, нарушения {lastSaveResponse.violations_count},
          отвечено {lastSaveResponse.answered_count}/{lastSaveResponse.total_count}
        </Alert>
      )}
    </Box>
  );
}
