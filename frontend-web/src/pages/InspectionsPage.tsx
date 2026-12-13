import { useState, useEffect } from 'react';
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
import { Delete as DeleteIcon, Edit as EditIcon } from '@mui/icons-material';
import { Search as SearchIcon, Add as AddIcon } from '@mui/icons-material';
import { useInspections, useIsAdmin, useDeleteInspection } from '@/hooks/useInspections';
import { useNavigate } from 'react-router-dom';
import { toastStore } from '@/stores/toastStore';
import type { Inspection } from '@/types/inspection';

const inspectionStatusMap: Record<string, { label: string; color: string }> = {
  draft: { label: 'Черновик', color: 'default' },
  in_progress: { label: 'В процессе', color: 'warning' },
  completed: { label: 'Завершена', color: 'success' },
  submitted: { label: 'Отправлена', color: 'info' },
  archived: { label: 'Архив', color: 'default' },
};

const inspectionTypeMap: Record<string, { label: string }> = {
  repair: { label: 'Ремонтное' },
  hot_work: { label: 'Открытый огонь' },
  work_at_height: { label: 'На высоте' },
  gas_dangerous: { label: 'Газоопасные' },
  earth_work: { label: 'Земляные работы' },
  lifting: { label: 'Грузоподъёмные' },
  electrical: { label: 'Электробезопасность' },
  workspace: { label: 'Рабочее место' },
};

const statusOptions = ['all', ...Object.keys(inspectionStatusMap)];

export default function InspectionsPage() {
  const navigate = useNavigate();
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');
  const isAdmin = useIsAdmin();

  const [deleteDialogOpen, setDeleteDialogOpen] = useState(false);
  const [deletingInspectionId, setDeletingInspectionId] = useState<string | null>(null);

  const deleteMutation = useDeleteInspection();
  const { data: inspections = [], isLoading, error } = useInspections(
    statusFilter !== 'all' ? { status: statusFilter as any } : undefined
  );

  // Debug logging for InspectionsPage emptiness issue
  useEffect(() => {
    console.log('[InspectionsPage] data:', inspections.length, 'items, isLoading:', isLoading, 'error:', error);
    if (inspections.length > 0) console.log('[InspectionsPage] first item:', inspections[0]);
  }, [inspections, isLoading, error]);

  const filtered = inspections.filter((insp) => {
    if (!search) return true;
    const searchLower = search.toLowerCase();
    const inspNo = ((insp as any).inspection_no || '').toLowerCase();
    const workOrder = ((insp as any).work_order_no || '').toLowerCase();
    return inspNo.includes(searchLower) || workOrder.includes(searchLower);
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

  return (
    <Box>
      <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 3 }}>
        <Typography variant="h5" sx={{ fontWeight: 600 }}>
          Инспекции
        </Typography>
        <Button
          variant="contained"
          startIcon={<AddIcon />}
          onClick={() => navigate('/inspections/new')}
          sx={{
            background: `linear-gradient(135deg, #1976d2 0%, #1565c0 100%)`,
          }}
        >
          Новая инспекция
        </Button>
      </Box>

      <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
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
                  <TableCell>Статус</TableCell>
                  <TableCell>Дата создания</TableCell>
                  <TableCell>Источник</TableCell>
                  <TableCell align="right">Оценка</TableCell>
                  <TableCell align="center">Нарушения</TableCell>
                  <TableCell align="center">Действия</TableCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {filtered.map((insp) => (
                  <TableRow key={insp.id} hover>
                    <TableCell>
                      <Typography variant="body2" sx={{ fontWeight: 500, fontFamily: 'monospace' }}>
                        {(insp as any).inspection_no || '—'}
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
                      <IconButton size="small" onClick={() => navigate(`/inspections/${insp.id}`)}>
                        <EditIcon fontSize="small" />
                      </IconButton>
                      {isAdmin && (
                        <IconButton size="small" onClick={() => handleDelete(insp.id)} color="error">
                          <DeleteIcon fontSize="small" />
                        </IconButton>
                      )}
                    </TableCell>
                  </TableRow>
                ))}
                {filtered.length === 0 && (
                  <TableRow>
                    <TableCell colSpan={7} align="center">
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
