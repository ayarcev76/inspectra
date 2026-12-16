import { useState, useEffect, useCallback } from 'react';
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
  IconButton,
  Button,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  TextField,
  FormControlLabel,
  Switch,
  Alert,
  CircularProgress,
  TablePagination,
} from '@mui/material';
import {
  Add as AddIcon,
  Edit as EditIcon,
  Delete as DeleteIcon,
  Save as SaveIcon,
  Cancel as CancelIcon,
  Category as CategoryIcon,
} from '@mui/icons-material';
import {
  getChecklistTypes,
  createChecklistType,
  updateChecklistType,
  deleteChecklistType,
} from '@/api/checklistTypes';
import type { ChecklistTypeEntity } from '@/types/checklist';
import { useRefreshOnFocus } from '@/hooks/useRefreshOnFocus';

interface TypeFormData {
  code: string;
  name: string;
  description: string;
  is_active: boolean;
  order_index: number;
}

const emptyForm = (): TypeFormData => ({
  code: '',
  name: '',
  description: '',
  is_active: true,
  order_index: 0,
});

export default function ChecklistTypesPage() {
  const [types, setTypes] = useState<ChecklistTypeEntity[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);

  // Dialog state
  const [openDialog, setOpenDialog] = useState(false);
  const [editingType, setEditingType] = useState<ChecklistTypeEntity | null>(null);
  const [formData, setFormData] = useState<TypeFormData>(emptyForm());

  // Pagination
  const [page, setPage] = useState(0);
  const [rowsPerPage, setRowsPerPage] = useState(20);

  const loadTypes = useCallback(async () => {
    try {
      setLoading(true);
      setError(null);
      const data = await getChecklistTypes({ limit: 100, is_active: true });
      setTypes(data);
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка загрузки типов';
      setError(message);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadTypes();
  }, [loadTypes]);

  useRefreshOnFocus(loadTypes);

  const handleOpenCreate = () => {
    setEditingType(null);
    setFormData(emptyForm());
    setOpenDialog(true);
  };

  const handleOpenEdit = (type: ChecklistTypeEntity) => {
    setEditingType(type);
    setFormData({
      code: type.code,
      name: type.name,
      description: type.description || '',
      is_active: type.is_active,
      order_index: type.order_index,
    });
    setOpenDialog(true);
  };

  const handleCloseDialog = () => {
    setOpenDialog(false);
    setEditingType(null);
    setFormData(emptyForm());
  };

  const handleSave = async () => {
    if (!formData.code.trim() || !formData.name.trim()) {
      setError('Заполните поля "Code" и "Name"');
      return;
    }

    try {
      setError(null);
      setSuccess(null);

      if (editingType) {
        await updateChecklistType(editingType.id, formData);
        setSuccess('Тип обновлён');
      } else {
        await createChecklistType(formData);
        setSuccess('Тип создан');
      }

      handleCloseDialog();
      loadTypes();
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка сохранения';
      setError(message);
    }
  };

  const handleDelete = async (id: string) => {
    if (!window.confirm('Удалить этот тип?')) return;

    try {
      setError(null);
      setSuccess(null);
      await deleteChecklistType(id);
      setSuccess('Тип удалён');
      loadTypes();
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка удаления';
      setError(message);
    }
  };

  const handleChangePage = (_: unknown, newPage: number) => {
    setPage(newPage);
  };

  const handleChangeRowsPerPage = (event: React.ChangeEvent<HTMLInputElement>) => {
    setRowsPerPage(parseInt(event.target.value, 10));
    setPage(0);
  };

  if (loading) {
    return (
      <Box sx={{ display: 'flex', justifyContent: 'center', p: 4 }}>
        <CircularProgress />
      </Box>
    );
  }

  return (
    <Box>
      <Box
        sx={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: 2,
          mb: 2,
          p: { xs: 2, md: 3 },
          borderRadius: 3,
          background: 'linear-gradient(135deg, #1565c0 0%, #1e88e5 50%, #42a5f5 100%)',
          color: '#fff',
          boxShadow: '0 8px 24px rgba(21, 101, 192, 0.30)',
          flexWrap: 'wrap',
        }}
      >
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 2 }}>
          <Box
            sx={{
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              width: 44,
              height: 44,
              borderRadius: 2,
              bgcolor: 'rgba(255,255,255,0.18)',
            }}
          >
            <CategoryIcon sx={{ fontSize: 26 }} />
          </Box>
          <Box>
            <Typography variant="h5" sx={{ fontWeight: 700, color: '#fff' }}>
              Типы чек-листов
            </Typography>
            <Typography variant="body2" sx={{ color: 'rgba(255,255,255,0.85)' }}>
              Ключи и названия типов работ для чек-листов.
            </Typography>
          </Box>
        </Box>
        <Button
          variant="contained"
          startIcon={<AddIcon />}
          onClick={handleOpenCreate}
          sx={{
            background: 'linear-gradient(135deg, rgba(255,255,255,0.25) 0%, rgba(255,255,255,0.05) 100%)',
            color: '#fff',
            border: '1px solid rgba(255,255,255,0.5)',
            '&:hover': { bgcolor: 'rgba(255,255,255,0.15)' },
          }}
        >
          Добавить тип
        </Button>
      </Box>

      {error && (
        <Alert severity="error" sx={{ mb: 2 }} onClose={() => setError(null)}>
          {error}
        </Alert>
      )}

      {success && (
        <Alert severity="success" sx={{ mb: 2 }} onClose={() => setSuccess(null)}>
          {success}
        </Alert>
      )}

      <Paper sx={{ borderRadius: 3, overflow: 'hidden', boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
        <TableContainer>
          <Table>
            <TableHead>
              <TableRow>
                <TableCell>Code</TableCell>
                <TableCell>Название</TableCell>
                <TableCell>Описание</TableCell>
                <TableCell>Порядок</TableCell>
                <TableCell>Статус</TableCell>
                <TableCell align="right">Действия</TableCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {types
                .sort((a, b) => a.order_index - b.order_index)
                .slice(page * rowsPerPage, page * rowsPerPage + rowsPerPage)
                .map((type) => (
                  <TableRow key={type.id} hover>
                    <TableCell>
                      <Typography variant="body2" sx={{ fontFamily: 'monospace' }}>
                        {type.code}
                      </Typography>
                    </TableCell>
                    <TableCell>
                      <Typography variant="body2" sx={{ fontWeight: 500 }}>
                        {type.name}
                      </Typography>
                    </TableCell>
                    <TableCell>
                      <Typography variant="body2" color="text.secondary" sx={{ maxWidth: 300 }}>
                        {type.description || '—'}
                      </Typography>
                    </TableCell>
                    <TableCell>{type.order_index}</TableCell>
                    <TableCell>
                      <Chip
                        label={type.is_active ? 'Активен' : 'Неактивен'}
                        size="small"
                        color={type.is_active ? 'success' : 'default'}
                      />
                    </TableCell>
                    <TableCell align="right">
                      <IconButton size="small" onClick={() => handleOpenEdit(type)}>
                        <EditIcon fontSize="small" />
                      </IconButton>
                      <IconButton size="small" color="error" onClick={() => handleDelete(type.id)}>
                        <DeleteIcon fontSize="small" />
                      </IconButton>
                    </TableCell>
                  </TableRow>
                ))}
              {types.length === 0 && (
                <TableRow>
                  <TableCell colSpan={6} align="center">
                    <Typography variant="body2" color="text.secondary">
                      Типы чек-листов не найдены
                    </Typography>
                  </TableCell>
                </TableRow>
              )}
            </TableBody>
          </Table>
        </TableContainer>

        <TablePagination
          component="div"
          count={types.length}
          page={page}
          onPageChange={handleChangePage}
          rowsPerPage={rowsPerPage}
          onRowsPerPageChange={handleChangeRowsPerPage}
          rowsPerPageOptions={[10, 20, 50]}
        />
      </Paper>

      {/* Create/Edit Dialog v1.9 */}
      <Dialog
        open={openDialog}
        onClose={handleCloseDialog}
        maxWidth="sm"
        fullWidth
      >
        <DialogTitle>
          {editingType ? 'Редактировать тип' : 'Новый тип'}
        </DialogTitle>
        <DialogContent sx={{ pt: 3 }}>
          <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2, mt: 1 }}>
            <TextField
              fullWidth
              label="Code (ключ)"
              value={formData.code}
              onChange={(e) => setFormData({ ...formData, code: e.target.value })}
              helperText="Уникальный ключ: repair, hot_work, etc."
              disabled={!!editingType}
              required
            />
            <TextField
              fullWidth
              label="Название"
              value={formData.name}
              onChange={(e) => setFormData({ ...formData, name: e.target.value })}
              helperText="Отображается в UI"
              required
            />
            <TextField
              fullWidth
              label="Описание"
              value={formData.description}
              onChange={(e) => setFormData({ ...formData, description: e.target.value })}
              multiline
              rows={3}
              helperText="Краткое описание типа"
            />
            <TextField
              fullWidth
              label="Порядок"
              type="number"
              value={formData.order_index}
              onChange={(e) => setFormData({ ...formData, order_index: parseInt(e.target.value, 10) || 0 })}
              helperText="Порядок отображения в списке"
            />
            <FormControlLabel
              control={
                <Switch
                  checked={formData.is_active}
                  onChange={(e) => setFormData({ ...formData, is_active: e.target.checked })}
                />
              }
              label="Активен"
            />
          </Box>
        </DialogContent>
        <DialogActions>
          <Button onClick={handleCloseDialog} startIcon={<CancelIcon />}>
            Отмена
          </Button>
          <Button
            onClick={handleSave}
            variant="contained"
            startIcon={<SaveIcon />}
          >
            Сохранить
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
}
