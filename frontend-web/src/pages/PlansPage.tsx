import { useState, useMemo, useEffect } from 'react';
import {
  Paper,
  Typography,
  Box,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  Chip,
  Button,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  TextField,
  MenuItem,
  IconButton,
  CircularProgress,
  Alert,
  FormControl,
  InputLabel,
  Select,
  SelectChangeEvent,
  Divider,
  Grid,
  Card,
  CardContent,
  Stack,
  FormControlLabel,
  Checkbox,
} from '@mui/material';
import {
  CalendarMonth as PlanIcon,
  Add as AddIcon,
  Delete as DeleteIcon,
  Edit as EditIcon,
  Assignment as AssignmentIcon,
} from '@mui/icons-material';
import { usePlans, useCreatePlan, useDeletePlan } from '@/hooks/usePlans';
import { getEnterprises } from '@/api/plans';
import type { MonthlyPlan, MonthlyPlanCreate, ChecklistType } from '@/api/plans';

const CHECKLIST_TYPE_LABELS: Record<ChecklistType, string> = {
  repair: 'Ремонтное',
  hot_work: 'Открытый огонь',
  work_at_height: 'На высоте',
  gas_dangerous: 'Газоопасные',
  earth_work: 'Земляные работы',
  lifting: 'Грузоподъёмные',
  electrical: 'Электробезопасность',
  workspace: 'Рабочее место',
};

const CHECKLIST_TYPES: ChecklistType[] = Object.keys(CHECKLIST_TYPE_LABELS) as ChecklistType[];

const MONTH_NAMES = [
  'Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь',
  'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь',
];

const STATUS_LABELS: Record<string, { label: string; color: string }> = {
  draft: { label: 'Черновик', color: 'default' },
  in_progress: { label: 'В процессе', color: 'warning' },
  completed: { label: 'Завершён', color: 'success' },
  submitted: { label: 'Отправлен', color: 'info' },
  archived: { label: 'Архив', color: 'default' },
};

export default function PlansPage() {
  const { data: plans, isLoading, error } = usePlans();
  const createPlan = useCreatePlan();
  const deletePlan = useDeletePlan();
  const [openDialog, setOpenDialog] = useState(false);
  const [deleteId, setDeleteId] = useState<string | null>(null);
  const [enterprises, setEnterprises] = useState<{ id: string; name: string }[]>([]);
  const [errorToast, setErrorToast] = useState<string | null>(null);

  // Form state
  const [year, setYear] = useState(new Date().getFullYear());
  const [month, setMonth] = useState(new Date().getMonth() + 1);

  // Items state
  const [planItems, setPlanItems] = useState<Array<{ checklist_type: ChecklistType; planned_count: number }>>(
    CHECKLIST_TYPES.map((ct) => ({ checklist_type: ct, planned_count: 1 }))
  );

  const loadData = async () => {
    try {
      const data = await getEnterprises();
      setEnterprises(data || []);
    } catch (err: unknown) {
      setErrorToast(err instanceof Error ? err.message : 'Ошибка загрузки данных');
    }
  };

  useEffect(() => {
    loadData();
  }, []);

  const handleCreate = async () => {
    setErrorToast(null);
    try {
      const data: MonthlyPlanCreate = { year, month, items: planItems.filter((p) => p.planned_count > 0) };
      if (data.items.length === 0) {
        setErrorToast('Укажите количество хотя бы для одного типа');
        return;
      }
      await createPlan.mutateAsync(data);
      setOpenDialog(false);
    } catch (err: unknown) {
      setErrorToast(err instanceof Error ? err.message : 'Ошибка создания плана');
    }
  };

  const handleDelete = async () => {
    if (!deleteId) return;
    try {
      await deletePlan.mutateAsync(deleteId);
      setDeleteId(null);
    } catch (err: unknown) {
      setErrorToast(err instanceof Error ? err.message : 'Ошибка удаления плана');
    }
  };

  const handleSetChecklistType = (index: number, ct: ChecklistType) => {
    setPlanItems((prev) => {
      const next = [...prev];
      next[index] = { checklist_type: ct, planned_count: next[index].planned_count };
      return next;
    });
  };

  const handleSetCount = (index: number, count: number) => {
    setPlanItems((prev) => {
      const next = [...prev];
      next[index] = { ...next[index], planned_count: Math.max(0, count) };
      return next;
    });
  };

  const totalPlans = useMemo(
    () => (plans || []).reduce((sum, p) => sum + p.items.reduce((s, i) => s + i.planned_count, 0), 0),
    [plans]
  );

  if (isLoading) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', p: 4 }}>
        <CircularProgress />
      </Box>
    );
  }

  return (
    <Box>
      <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 3 }}>
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
          <PlanIcon />
          <Typography variant="h5" sx={{ fontWeight: 600 }}>
            Месячные планы
          </Typography>
        </Box>
        <Button
          variant="contained"
          startIcon={<AddIcon />}
          onClick={() => setOpenDialog(true)}
          sx={{
            background: `linear-gradient(135deg, #1976d2 0%, #1565c0 100%)`,
          }}
        >
          Новый план
        </Button>
      </Box>

      {/* Summary Cards */}
      <Grid container spacing={3} sx={{ mb: 3 }}>
        <Grid item xs={12} sm={4}>
          <Card>
            <CardContent>
              <Typography variant="body2" color="text.secondary">
                Всего планов
              </Typography>
              <Typography variant="h4" sx={{ fontWeight: 700 }}>
                {plans?.length || 0}
              </Typography>
            </CardContent>
          </Card>
        </Grid>
        <Grid item xs={12} sm={4}>
          <Card>
            <CardContent>
              <Typography variant="body2" color="text.secondary">
                Всего инспекций
              </Typography>
              <Typography variant="h4" sx={{ fontWeight: 700 }}>
                {totalPlans}
              </Typography>
            </CardContent>
          </Card>
        </Grid>
        <Grid item xs={12} sm={4}>
          <Card>
            <CardContent>
              <Typography variant="body2" color="text.secondary">
                Текущий месяц
              </Typography>
              <Typography variant="h4" sx={{ fontWeight: 700 }}>
                {MONTH_NAMES[month - 1]} {year}
              </Typography>
            </CardContent>
          </Card>
        </Grid>
      </Grid>

      {errorToast && (
        <Alert severity="error" sx={{ mb: 2 }} onClose={() => setErrorToast(null)}>
          {errorToast}
        </Alert>
      )}

      {/* Plans Table */}
      <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
        <Box sx={{ px: 2, py: 2 }}>
          <Typography variant="h6" sx={{ fontWeight: 600 }}>
            Список планов
          </Typography>
        </Box>
        <Divider />

        {plans && plans.length === 0 ? (
          <Box sx={{ p: 4, textAlign: 'center' }}>
            <Typography variant="body2" color="text.secondary">
              Нет созданных планов
            </Typography>
          </Box>
        ) : (
          <TableContainer>
            <Table>
              <TableHead>
                <TableRow>
                  <TableCell>Период</TableCell>
                  <TableCell>Тип чек-листа</TableCell>
                  <TableCell align="right">Кол-во</TableCell>
                  <TableCell>Статус</TableCell>
                  <TableCell align="right">Действия</TableCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {plans?.map((plan) =>
                  plan.items.map((item, idx) => (
                    <TableRow
                      key={plan.id}
                      sx={{
                        bgcolor: idx === 0 ? '#f8fafc' : 'transparent',
                        '&:last-child': { display: idx !== plan.items.length - 1 ? 'none' : 'table-row' },
                      }}
                    >
                      {idx === 0 && (
                        <TableCell
                          rowSpan={plan.items.length}
                          sx={{ fontWeight: 600, verticalAlign: 'top' }}
                        >
                          <Typography variant="body2">
                            {MONTH_NAMES[plan.month - 1]} {plan.year}
                          </Typography>
                          <Typography variant="caption" color="text.secondary">
                            Создан: {new Date(plan.created_at).toLocaleDateString('ru-RU')}
                          </Typography>
                        </TableCell>
                      )}
                      <TableCell>
                        <Chip label={CHECKLIST_TYPE_LABELS[item.checklist_type]} size="small" variant="outlined" />
                      </TableCell>
                      <TableCell align="right">
                        <Typography variant="body2" sx={{ fontWeight: 600 }}>
                          {item.planned_count}
                        </Typography>
                      </TableCell>
                      {idx === 0 && (
                        <TableCell rowSpan={plan.items.length}>
                          <Chip
                            label={STATUS_LABELS[plan.status]?.label || plan.status}
                            size="small"
                            color={STATUS_LABELS[plan.status]?.color as any}
                            variant="outlined"
                          />
                        </TableCell>
                      )}
                      {idx === plan.items.length - 1 && (
                        <TableCell align="right" rowSpan={plan.items.length}>
                          <IconButton
                            size="small"
                            onClick={() => setDeleteId(plan.id)}
                            sx={{ color: 'error.main' }}
                          >
                            <DeleteIcon fontSize="small" />
                          </IconButton>
                        </TableCell>
                      )}
                    </TableRow>
                  ))
                )}
              </TableBody>
            </Table>
          </TableContainer>
        )}
      </Paper>

      {/* Create Dialog */}
      <Dialog open={openDialog} onClose={() => setOpenDialog(false)} maxWidth="md" fullWidth>
        <DialogTitle>Создать месячный план</DialogTitle>
        <DialogContent sx={{ pt: 3 }}>
          <Grid container spacing={2} sx={{ mb: 2 }}>
            <Grid item xs={6}>
              <TextField
                label="Год"
                type="number"
                value={year}
                onChange={(e) => setYear(parseInt(e.target.value) || new Date().getFullYear())}
                fullWidth
                size="small"
                inputProps={{ min: 2024, max: 2030 }}
              />
            </Grid>
            <Grid item xs={6}>
              <FormControl fullWidth size="small">
                <InputLabel>Месяц</InputLabel>
                <Select
                  value={String(month)}
                  label="Месяц"
                  onChange={(e: SelectChangeEvent) => setMonth(Number(e.target.value))}
                >
                  {MONTH_NAMES.map((name, idx) => (
                    <MenuItem key={idx + 1} value={String(idx + 1)}>
                      {name}
                    </MenuItem>
                  ))}
                </Select>
              </FormControl>
            </Grid>
          </Grid>

          <Divider sx={{ my: 2 }} />

          <Typography variant="subtitle2" sx={{ mb: 1, fontWeight: 600 }}>
            Типы чек-листов
          </Typography>
          <Stack spacing={2}>
            {planItems.map((item, idx) => (
              <Grid key={idx} container spacing={2} alignItems="center">
                <Grid item xs={7}>
                  <FormControl fullWidth size="small">
                    <InputLabel>Тип</InputLabel>
                    <Select
                      value={item.checklist_type}
                      label="Тип"
                      onChange={(e) => handleSetChecklistType(idx, e.target.value as ChecklistType)}
                    >
                      {CHECKLIST_TYPES.map((ct) => (
                        <MenuItem key={ct} value={ct}>
                          {CHECKLIST_TYPE_LABELS[ct]}
                        </MenuItem>
                      ))}
                    </Select>
                  </FormControl>
                </Grid>
                <Grid item xs={4}>
                  <TextField
                    label="Кол-во"
                    type="number"
                    value={item.planned_count}
                    onChange={(e) => handleSetCount(idx, parseInt(e.target.value) || 0)}
                    fullWidth
                    size="small"
                    inputProps={{ min: 0 }}
                  />
                </Grid>
                <Grid item xs={1}>
                  <FormControlLabel
                    control={
                      <Checkbox
                        checked={item.planned_count > 0}
                        onChange={(e) => handleSetCount(idx, e.target.checked ? 1 : 0)}
                        size="small"
                      />
                    }
                    label=""
                    sx={{ mr: 0 }}
                  />
                </Grid>
              </Grid>
            ))}
          </Stack>
        </DialogContent>
        <DialogActions sx={{ px: 3, pb: 2 }}>
          <Button onClick={() => setOpenDialog(false)}>Отмена</Button>
          <Button
            variant="contained"
            onClick={handleCreate}
            disabled={createPlan.isPending}
          >
            {createPlan.isPending ? <CircularProgress size={20} /> : 'Создать'}
          </Button>
        </DialogActions>
      </Dialog>

      {/* Delete Confirmation */}
      <Dialog open={!!deleteId} onClose={() => setDeleteId(null)}>
        <DialogTitle>Подтверждение удаления</DialogTitle>
        <DialogContent>
          <Typography>Удалить этот план?</Typography>
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setDeleteId(null)}>Отмена</Button>
          <Button variant="contained" color="error" onClick={handleDelete} disabled={deletePlan.isPending}>
            {deletePlan.isPending ? <CircularProgress size={20} /> : 'Удалить'}
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
}
