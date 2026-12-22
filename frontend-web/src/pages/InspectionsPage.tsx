import { useState } from 'react';
import {
  Paper,
  Typography,
  Box,
  TextField,
  InputAdornment,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  Chip,
  Button,
  MenuItem,
  FormControl,
  InputLabel,
  Select,
  SelectChangeEvent,
  Divider,
  IconButton,
  CircularProgress,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
} from '@mui/material';
import {
  Delete as DeleteIcon,
  Edit as EditIcon,
  Visibility as VisibilityIcon,
} from '@mui/icons-material';
import { Search as SearchIcon, Add as AddIcon, FactCheck as FactCheckIcon } from '@mui/icons-material';
import {
  useInspections,
  useIsAdmin,
  useIsFullAdmin,
  useDeleteInspection,
  useDeleteAllInspections,
} from '@/hooks/useInspections';
import { useNavigate } from 'react-router-dom';
import { toastStore } from '@/stores/toastStore';
import type { Inspection } from '@/types/inspection';
import PageHeader from '@/components/PageHeader';

const inspectionStatusMap: Record<string, { label: string; color: string }> = {
  draft: { label: 'Черновик', color: 'default' },
  in_progress: { label: 'В процессе', color: 'warning' },
  completed: { label: 'Завершено', color: 'success' },
  archived: { label: 'Архив', color: 'default' },
};

const statusOptions = ['all', ...Object.keys(inspectionStatusMap)];

export default function InspectionsPage() {
  const navigate = useNavigate();
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');
  const isAdmin = useIsAdmin();
  const isFullAdmin = useIsFullAdmin();

  const [deleteDialogOpen, setDeleteDialogOpen] = useState(false);
  const [deletingInspectionId, setDeletingInspectionId] = useState<string | null>(null);
  const [deleteAllDialogOpen, setDeleteAllDialogOpen] = useState(false);

  const deleteMutation = useDeleteInspection();
  const deleteAllMutation = useDeleteAllInspections();
  const { data: inspections = [], isLoading, error } = useInspections(
    statusFilter !== 'all' ? { status: statusFilter as any } : undefined
  );

  const filtered = (inspections as Inspection[]).filter((insp: Inspection) => {
    if (!search) return true;
    const searchLower = search.toLowerCase();
    const inspNo = (insp.inspection_no || '').toLowerCase();
    const workOrder = (insp.work_order_no || '').toLowerCase();
    const inspector = (insp.primary_inspector_name || '').toLowerCase();
    return (
      inspNo.includes(searchLower) ||
      workOrder.includes(searchLower) ||
      inspector.includes(searchLower)
    );
  });

  const handleStatusChange = (e: SelectChangeEvent) => {
    setStatusFilter(e.target.value);
  };

  const handleDelete = (id: string) => {
    setDeletingInspectionId(id);
    setDeleteDialogOpen(true);
  };

  const handleConfirmDelete = async () => {
    if (!deletingInspectionId) return;
    try {
      await deleteMutation.mutateAsync(deletingInspectionId);
      setDeleteDialogOpen(false);
      setDeletingInspectionId(null);
      toastStore.getState().addToast({ message: 'Инспекция удалена', type: 'success' });
    } catch {
      toastStore.getState().addToast({ message: 'Ошибка удаления', type: 'error' });
    }
  };

  const handleConfirmDeleteAll = async () => {
    try {
      const result = await deleteAllMutation.mutateAsync();
      setDeleteAllDialogOpen(false);
      toastStore.getState().addToast({
        message: `Удалено инспекций: ${result.deleted}`,
        type: 'success',
      });
    } catch {
      toastStore.getState().addToast({ message: 'Ошибка удаления инспекций', type: 'error' });
    }
  };

  return (
    <Box>
      <PageHeader
        icon={<FactCheckIcon sx={{ fontSize: 32 }} />}
        title="Инспекции"
        subtitle="Управление инспекциями производственной безопасности и их статусами."
        action={
          <Box sx={{ display: 'flex', gap: 1.5, flexWrap: 'wrap' }}>
            {isFullAdmin && (
              <Button
                variant="outlined"
                color="error"
                startIcon={<DeleteIcon />}
                onClick={() => setDeleteAllDialogOpen(true)}
                sx={{
                  color: '#fff',
                  borderColor: 'rgba(255,255,255,0.6)',
                  '&:hover': { borderColor: '#fff', bgcolor: 'rgba(255,255,255,0.12)' },
                }}
              >
                Удалить все
              </Button>
            )}
            <Button
              variant="contained"
              startIcon={<AddIcon />}
              onClick={() => navigate('/inspections/new')}
              sx={{
                background: `linear-gradient(135deg, rgba(255,255,255,0.25) 0%, rgba(255,255,255,0.05) 100%)`,
                color: '#fff',
                border: '1px solid rgba(255,255,255,0.5)',
                '&:hover': { bgcolor: 'rgba(255,255,255,0.15)' },
              }}
            >
              Новая инспекция
            </Button>
          </Box>
        }
      />

      <Paper sx={{ borderRadius: 3, overflow: 'hidden', boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
        <Box sx={{ px: 2, py: 2, display: 'flex', gap: 2, flexWrap: 'wrap' }}>
          <TextField
            placeholder="Поиск..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            size="small"
            sx={{ flex: 1, minWidth: 200 }}
            InputProps={{
              startAdornment: (
                <InputAdornment position="start">
                  <SearchIcon color="action" />
                </InputAdornment>
              ),
            }}
          />
          <FormControl size="small" sx={{ minWidth: 160 }}>
            <InputLabel>Статус</InputLabel>
            <Select value={statusFilter} label="Статус" onChange={handleStatusChange}>
              {statusOptions.map((opt) => (
                <MenuItem key={opt} value={opt}>
                  {opt === 'all'
                    ? 'Все статусы'
                    : inspectionStatusMap[opt as keyof typeof inspectionStatusMap]?.label || opt}
                </MenuItem>
              ))}
            </Select>
          </FormControl>
        </Box>
        <Divider />

        {isLoading ? (
          <Box sx={{ display: 'flex', justifyContent: 'center', p: 4 }}>
            <CircularProgress />
          </Box>
        ) : error ? (
          <Box sx={{ p: 4, textAlign: 'center' }}>
            <Typography variant="body2" color="error">
              Ошибка загрузки инспекций
            </Typography>
          </Box>
        ) : (
          <TableContainer>
            <Table>
              <TableHead>
                <TableRow>
                  <TableCell>№</TableCell>
                  <TableCell>Подразделение</TableCell>
                  <TableCell>Инспектор</TableCell>
                  <TableCell>Статус</TableCell>
                  <TableCell>Дата создания</TableCell>
                  <TableCell>Источник</TableCell>
                  <TableCell align="right">Оценка</TableCell>
                  <TableCell align="center">Нарушения</TableCell>
                  <TableCell align="center">Действия</TableCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {filtered.map((insp: Inspection) => {
                  const isViewOnly = ['completed', 'archived'].includes(insp.status);
                  return (
                  <TableRow
                    key={insp.id}
                    hover
                    onClick={() => navigate(`/inspections/${insp.id}`)}
                    sx={{ cursor: 'pointer' }}
                  >
                    <TableCell>
                      <Typography variant="body2" sx={{ fontWeight: 500, fontFamily: 'monospace' }}>
                        {(insp as any).inspection_no || '—'}
                      </Typography>
                    </TableCell>
                    <TableCell>
                      <Typography variant="body2">
                        {(insp as any).department_name || '—'}
                      </Typography>
                    </TableCell>
                    <TableCell>
                      <Typography variant="body2">
                        {insp.primary_inspector_name || '—'}
                      </Typography>
                    </TableCell>
                    <TableCell>
                      <Chip
                        label={inspectionStatusMap[insp.status]?.label || insp.status}
                        size="small"
                        color={inspectionStatusMap[insp.status]?.color as any}
                        variant="outlined"
                      />
                    </TableCell>
                    <TableCell>
                      <Typography variant="body2" color="text.secondary">
                        {insp.created_at
                          ? new Date(insp.created_at).toLocaleString('ru-RU', {
                              day: '2-digit',
                              month: '2-digit',
                              year: 'numeric',
                              hour: '2-digit',
                              minute: '2-digit',
                            })
                          : '—'}
                      </Typography>
                    </TableCell>
                    <TableCell>
                      <Chip
                        label={(insp as any).source === 'mobile' ? 'Мобильное' : (insp as any).source === 'web' ? 'Веб' : '—'}
                        size="small"
                        variant="outlined"
                        color={(insp as any).source === 'mobile' ? 'secondary' : 'default'}
                      />
                    </TableCell>
                    <TableCell align="right">
                      {(insp as any).score != null ? (
                        <Typography
                          variant="body2"
                          sx={{
                            fontWeight: 600,
                            color:
                              (insp as any).score >= 85
                                ? 'success.main'
                                : (insp as any).score >= 60
                                  ? 'warning.main'
                                  : 'error.main',
                          }}
                        >
                          {(insp as any).score}%
                        </Typography>
                      ) : (
                        <Typography variant="body2" color="text.disabled">
                          —
                        </Typography>
                      )}
                    </TableCell>
                    <TableCell align="center">
                      {(insp as any).violations_count > 0 ? (
                        <Chip
                          label={(insp as any).violations_count}
                          size="small"
                          color={(insp as any).violations_count > 3 ? 'error' : 'warning'}
                        />
                      ) : (
                        <Typography variant="body2" color="text.disabled">
                          0
                        </Typography>
                      )}
                    </TableCell>
                    <TableCell align="center">
                      <IconButton
                        size="small"
                        onClick={(e) => {
                          e.stopPropagation();
                          navigate(`/inspections/${insp.id}`);
                        }}
                        title={isViewOnly ? 'Просмотреть инспекцию' : 'Открыть инспекцию'}
                      >
                        {isViewOnly ? (
                          <VisibilityIcon fontSize="small" />
                        ) : (
                          <EditIcon fontSize="small" />
                        )}
                      </IconButton>
                      {isAdmin && (
                        <IconButton
                          size="small"
                          onClick={(e) => {
                            e.stopPropagation();
                            handleDelete(insp.id);
                          }}
                          color="error"
                        >
                          <DeleteIcon fontSize="small" />
                        </IconButton>
                      )}
                    </TableCell>
                  </TableRow>
                  );
                })}
                {filtered.length === 0 && (
                  <TableRow>
                    <TableCell colSpan={9} align="center">
                      <Typography variant="body2" color="text.secondary">
                        Инспекции не найдены
                      </Typography>
                    </TableCell>
                  </TableRow>
                )}
              </TableBody>
            </Table>
          </TableContainer>
        )}
      </Paper>

      {/* Delete All Dialog */}
      <Dialog
        open={deleteAllDialogOpen}
        onClose={() => (deleteAllMutation.isPending ? undefined : setDeleteAllDialogOpen(false))}
        maxWidth="sm"
        fullWidth
      >
        <DialogTitle>Удалить все инспекции?</DialogTitle>
        <DialogContent>
          <Typography>
            Будут удалены все инспекции со всеми ответами и фотографиями.
            Это действие нельзя отменить.
          </Typography>
        </DialogContent>
        <DialogActions>
          <Button
            onClick={() => setDeleteAllDialogOpen(false)}
            disabled={deleteAllMutation.isPending}
          >
            Отмена
          </Button>
          <Button
            onClick={handleConfirmDeleteAll}
            variant="contained"
            color="error"
            disabled={deleteAllMutation.isPending}
          >
            {deleteAllMutation.isPending ? 'Удаление...' : 'Удалить все'}
          </Button>
        </DialogActions>
      </Dialog>

      {/* Delete Dialog */}
      <Dialog open={deleteDialogOpen} onClose={() => setDeleteDialogOpen(false)} maxWidth="sm" fullWidth>
        <DialogTitle>Удалить инспекцию?</DialogTitle>
        <DialogContent>
          <Typography>Это действие нельзя отменить. Все данные инспекции будут удалены.</Typography>
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setDeleteDialogOpen(false)}>Отмена</Button>
          <Button
            onClick={handleConfirmDelete}
            variant="contained"
            color="error"
            disabled={deleteMutation.isPending}
          >
            {deleteMutation.isPending ? 'Удаление...' : 'Удалить'}
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
}
