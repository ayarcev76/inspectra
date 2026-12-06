import { useState, useMemo } from 'react';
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
} from '@mui/material';
import {
  Assignment as AssignmentIcon,
  Add as AddIcon,
  Delete as DeleteIcon,
  Edit as EditIcon,
} from '@mui/icons-material';
import {
  useAssignments,
  useCreateAssignment,
  useDeleteAssignment,
} from '@/hooks/usePlans';
import { getUsers, getEnterprises, getDepartments } from '@/api/plans';
import type {
  InspectionAssignment,
  AssignmentCreate,
  ChecklistType,
} from '@/api/plans';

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

const STATUS_LABELS: Record<string, { label: string; color: string }> = {
  draft: { label: 'Черновик', color: 'default' },
  in_progress: { label: 'В процессе', color: 'warning' },
  completed: { label: 'Завершён', color: 'success' },
  submitted: { label: 'Отправлен', color: 'info' },
  archived: { label: 'Архив', color: 'default' },
};

export default function AssignmentsPage() {
  const { data: assignments, isLoading, error } = useAssignments();
  const createAssignment = useCreateAssignment();
  const deleteAssignment = useDeleteAssignment();
  const [openDialog, setOpenDialog] = useState(false);
  const [deleteId, setDeleteId] = useState<string | null>(null);
  const [users, setUsers] = useState<{ id: string; email: string; full_name?: string }[]>([]);
  const [enterprises, setEnterprises] = useState<{ id: string; name: string }[]>([]);
  const [departments, setDepartments] = useState<{ id: string; enterprise_id: string; name: string }[]>([]);
  const [errorToast, setErrorToast] = useState<string | null>(null);

  // Form state
  const [inspectorId, setInspectorId] = useState('');
  const [enterpriseId, setEnterpriseId] = useState('');
  const [departmentId, setDepartmentId] = useState('');
  const [checklistType, setChecklistType] = useState<ChecklistType>('repair');
  const [plannedCount, setPlannedCount] = useState(1);
  const [month, setMonth] = useState(new Date().getMonth() + 1);
  const [year, setYear] = useState(new Date().getFullYear());

  const loadData = async () => {
    try {
      const [usersData, enterprisesData] = await Promise.all([
        getUsers(),
        getEnterprises(),
      ]);
      setUsers(usersData || []);
      setEnterprises(enterprisesData || []);
    } catch (err: unknown) {
      setErrorToast(err instanceof Error ? err.message : 'Ошибка загрузки данных');
    }
  };

  const loadDepartments = async (eid: string) => {
    try {
      const data = await getDepartments(eid);
      setDepartments(data || []);
    } catch {
      setDepartments([]);
    }
  };

  const handleOpen = async () => {
    setOpenDialog(true);
    await loadData();
    setMonth(new Date().getMonth() + 1);
    setYear(new Date().getFullYear());
  };

  const handleClose = () => {
    setOpenDialog(false);
    resetForm();
  };

  const resetForm = () => {
    setInspectorId('');
    setEnterpriseId('');
    setDepartmentId('');
    setChecklistType('repair');
    setPlannedCount(1);
    setMonth(new Date().getMonth() + 1);
    setYear(new Date().getFullYear());
  };

  const handleCreate = async () => {
    setErrorToast(null);
    if (!inspectorId || !enterpriseId) {
      setErrorToast('Выберите инспектора и предприятие');
      return;
    }
    try {
      const data: AssignmentCreate = {
        inspector_id: inspectorId,
        enterprise_id: enterpriseId,
        department_id: departmentId || undefined,
        checklist_type: checklistType,
        planned_count: plannedCount,
        month,
        year,
      };
      await createAssignment.mutateAsync(data);
      handleClose();
    } catch (err: unknown) {
      setErrorToast(err instanceof Error ? err.message : 'Ошибка создания назначения');
    }
  };

  const handleDelete = async () => {
    if (!deleteId) return;
    try {
      await deleteAssignment.mutateAsync(deleteId);
      setDeleteId(null);
    } catch (err: unknown) {
      setErrorToast(err instanceof Error ? err.message : 'Ошибка удаления назначения');
    }
  };

  const filteredAssignments = useMemo(() => {
    if (!assignments) return [];
    return (assignments as InspectionAssignment[]).filter((a) => {
      if (month && a.month !== month) return false;
      if (year && a.year !== year) return false;
      return true;
    });
  }, [assignments, month, year]);

  const completedCount = useMemo(
    () => filteredAssignments.filter((a) => a.completed_count > 0).length,
    [filteredAssignments]
  );

  const [selectedEnterprise, setSelectedEnterprise] = useState<string | null>(null);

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
          <AssignmentIcon />
          <Typography variant="h5" sx={{ fontWeight: 600 }}>
            Назначения
          </Typography>
        </Box>
        <Button
          variant="contained"
          startIcon={<AddIcon />}
          onClick={handleOpen}
          sx={{
            background: `linear-gradient(135deg, #1976d2 0%, #1565c0 100%)`,
          }}
        >
          Новое назначение
        </Button>
      </Box>

      {/* Summary Cards */}
      <Grid container spacing={3} sx={{ mb: 3 }}>
        <Grid item xs={12} sm={4}>
          <Card>
            <CardContent>
              <Typography variant="body2" color="text.secondary">
                Всего назначений
              </Typography>
              <Typography variant="h4" sx={{ fontWeight: 700 }}>
                {assignments?.length || 0}
              </Typography>
            </CardContent>
          </Card>
        </Grid>
        <Grid item xs={12} sm={4}>
          <Card>
            <CardContent>
              <Typography variant="body2" color="text.secondary">
                С выполнением
              </Typography>
              <Typography variant="h4" sx={{ fontWeight: 700, color: 'success.main' }}>
                {completedCount}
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
                {month} / {year}
              </Typography>
            </CardContent>
          </Card>
        </Grid>
      </Grid>

      {/* Filters */}
      <Paper sx={{ borderRadius: 2, overflow: 'hidden', mb: 3 }}>
        <Box sx={{ p: 2, display: 'flex', gap: 2, flexWrap: 'wrap' }}>
          <TextField
            label="Год"
            type="number"
            value={year}
            onChange={(e) => setYear(parseInt(e.target.value) || new Date().getFullYear())}
            size="small"
            inputProps={{ min: 2024, max: 2030 }}
            sx={{ minWidth: 100 }}
          />
          <TextField
            label="Месяц"
            type="number"
            value={month}
            onChange={(e) => setMonth(parseInt(e.target.value) || new Date().getMonth() + 1)}
            size="small"
            inputProps={{ min: 1, max: 12 }}
            sx={{ minWidth: 100 }}
          />
          <FormControl size="small" sx={{ minWidth: 200 }}>
            <InputLabel>Предприятие</InputLabel>
            <Select
              value={selectedEnterprise || ''}
              label="Предприятие"
              onChange={(e: SelectChangeEvent) => {
                setSelectedEnterprise(e.target.value as string);
                if (e.target.value) loadDepartments(e.target.value);
                else setDepartments([]);
              }}
            >
              <MenuItem value="">
                <em>Все предприятия</em>
              </MenuItem>
              {enterprises.map((ent) => (
                <MenuItem key={ent.id} value={ent.id}>
                  {ent.name}
                </MenuItem>
              ))}
            </Select>
          </FormControl>
        </Box>
        <Divider />
      </Paper>

      {errorToast && (
        <Alert severity="error" sx={{ mb: 2 }} onClose={() => setErrorToast(null)}>
          {errorToast}
        </Alert>
      )}

      {/* Assignments Table */}
      <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
        <TableContainer>
          <Table>
            <TableHead>
              <TableRow>
                <TableCell>Инспектор</TableCell>
                <TableCell>Предприятие</TableCell>
                <TableCell>Подразделение</TableCell>
                <TableCell>Тип чек-листа</TableCell>
                <TableCell align="right">План / Выполнено</TableCell>
                <TableCell>Статус</TableCell>
                <TableCell align="right">Действия</TableCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {filteredAssignments.length === 0 ? (
                <TableRow>
                  <TableCell colSpan={7} align="center" sx={{ py: 4 }}>
                    <Typography variant="body2" color="text.secondary">
                      Нет назначений
                    </Typography>
                  </TableCell>
                </TableRow>
              ) : (
                filteredAssignments.map((assignment) => {
                  const inspector = users.find((u) => u.id === assignment.inspector_id);
                  const enterprise = enterprises.find((e) => e.id === assignment.enterprise_id);
                  const department = departments.find((d) => d.id === assignment.department_id);

                  return (
                    <TableRow key={assignment.id} hover>
                      <TableCell>
                        <Typography variant="body2" sx={{ fontWeight: 500 }}>
                          {inspector?.full_name || inspector?.email || '—'}
                        </Typography>
                      </TableCell>
                      <TableCell>
                        <Chip label={enterprise?.name || '—'} size="small" variant="outlined" />
                      </TableCell>
                      <TableCell>{department?.name || '—'}</TableCell>
                      <TableCell>
                        <Chip
                          label={CHECKLIST_TYPE_LABELS[assignment.checklist_type]}
                          size="small"
                          variant="outlined"
                        />
                      </TableCell>
                      <TableCell align="right">
                        <Typography variant="body2" sx={{ fontWeight: 600 }}>
                          {assignment.planned_count} / {assignment.completed_count}
                        </Typography>
                      </TableCell>
                      <TableCell>
                        <Chip
                          label={STATUS_LABELS[assignment.status]?.label || assignment.status}
                          size="small"
                          color={STATUS_LABELS[assignment.status]?.color as any}
                          variant="outlined"
                        />
                      </TableCell>
                      <TableCell align="right">
                        <IconButton
                          size="small"
                          onClick={() => setDeleteId(assignment.id)}
                          sx={{ color: 'error.main' }}
                        >
                          <DeleteIcon fontSize="small" />
                        </IconButton>
                      </TableCell>
                    </TableRow>
                  );
                })
              )}
            </TableBody>
          </Table>
        </TableContainer>
      </Paper>

      {/* Create Dialog */}
      <Dialog open={openDialog} onClose={handleClose} maxWidth="sm" fullWidth>
        <DialogTitle>Новое назначение</DialogTitle>
        <DialogContent sx={{ pt: 3 }}>
          <Grid container spacing={2}>
            <Grid item xs={12}>
              <FormControl fullWidth size="small">
                <InputLabel>Инспектор</InputLabel>
                <Select
                  value={inspectorId}
                  label="Инспектор"
                  onChange={(e: SelectChangeEvent) => setInspectorId(e.target.value as string)}
                >
                  {users.map((user) => (
                    <MenuItem key={user.id} value={user.id}>
                      {user.full_name || user.email}
                    </MenuItem>
                  ))}
                </Select>
              </FormControl>
            </Grid>
            <Grid item xs={12}>
              <FormControl fullWidth size="small">
                <InputLabel>Предприятие</InputLabel>
                <Select
                  value={enterpriseId}
                  label="Предприятие"
                  onChange={(e: SelectChangeEvent) => {
                    setEnterpriseId(e.target.value as string);
                    setDepartmentId('');
                    loadDepartments(e.target.value as string);
                  }}
                >
                  {enterprises.map((ent) => (
                    <MenuItem key={ent.id} value={ent.id}>
                      {ent.name}
                    </MenuItem>
                  ))}
                </Select>
              </FormControl>
            </Grid>
            <Grid item xs={12}>
              <FormControl fullWidth size="small">
                <InputLabel>Подразделение</InputLabel>
                <Select
                  value={departmentId}
                  label="Подразделение"
                  onChange={(e: SelectChangeEvent) => setDepartmentId(e.target.value as string)}
                >
                  <MenuItem value="">
                    <em>Не выбрано</em>
                  </MenuItem>
                  {departments.map((dept) => (
                    <MenuItem key={dept.id} value={dept.id}>
                      {dept.name}
                    </MenuItem>
                  ))}
                </Select>
              </FormControl>
            </Grid>
            <Grid item xs={6}>
              <FormControl fullWidth size="small">
                <InputLabel>Тип чек-листа</InputLabel>
                <Select
                  value={checklistType}
                  label="Тип чек-листа"
                  onChange={(e: SelectChangeEvent) => setChecklistType(e.target.value as ChecklistType)}
                >
                  {CHECKLIST_TYPES.map((ct) => (
                    <MenuItem key={ct} value={ct}>
                      {CHECKLIST_TYPE_LABELS[ct]}
                    </MenuItem>
                  ))}
                </Select>
              </FormControl>
            </Grid>
            <Grid item xs={6}>
              <TextField
                label="Кол-во"
                type="number"
                value={plannedCount}
                onChange={(e) => setPlannedCount(parseInt(e.target.value) || 1)}
                fullWidth
                size="small"
                inputProps={{ min: 1 }}
              />
            </Grid>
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
              <TextField
                label="Месяц"
                type="number"
                value={month}
                onChange={(e) => setMonth(parseInt(e.target.value) || new Date().getMonth() + 1)}
                fullWidth
                size="small"
                inputProps={{ min: 1, max: 12 }}
              />
            </Grid>
          </Grid>
        </DialogContent>
        <DialogActions sx={{ px: 3, pb: 2 }}>
          <Button onClick={handleClose}>Отмена</Button>
          <Button
            variant="contained"
            onClick={handleCreate}
            disabled={createAssignment.isPending}
          >
            {createAssignment.isPending ? <CircularProgress size={20} /> : 'Создать'}
          </Button>
        </DialogActions>
      </Dialog>

      {/* Delete Confirmation */}
      <Dialog open={!!deleteId} onClose={() => setDeleteId(null)}>
        <DialogTitle>Подтверждение удаления</DialogTitle>
        <DialogContent>
          <Typography>Удалить это назначение?</Typography>
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setDeleteId(null)}>Отмена</Button>
          <Button variant="contained" color="error" onClick={handleDelete} disabled={deleteAssignment.isPending}>
            {deleteAssignment.isPending ? <CircularProgress size={20} /> : 'Удалить'}
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
}
