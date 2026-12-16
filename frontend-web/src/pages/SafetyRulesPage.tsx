import { useState, useEffect, useCallback } from 'react';
import {
  Paper,
  Typography,
  Box,
  TextField,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  Chip,
  IconButton,
  CircularProgress,
  Alert,
  Button,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  FormControlLabel,
  Switch,
  Tooltip,
  TablePagination,
} from '@mui/material';
import {
  Add as AddIcon,
  Edit as EditIcon,
  Delete as DeleteIcon,
  GppMaybe as GppMaybeIcon,
} from '@mui/icons-material';
import {
  getSafetyRules,
  createSafetyRule,
  updateSafetyRule,
  deleteSafetyRule,
} from '@/api/checklists';
import { useSafetyRules } from '@/hooks/useChecklists';
import { useRefreshOnFocus } from '@/hooks/useRefreshOnFocus';
interface GlobalSafetyRule {
  id: string;
  name: string;
  code: string;
  description: string | null;
  is_active: boolean;
  order_index: number;
  created_at: string;
  updated_at: string;
}

interface GlobalSafetyRuleCreate {
  name: string;
  code: string;
  description?: string | null;
  is_active?: boolean;
  order_index?: number;
}

interface GlobalSafetyRuleUpdate {
  name?: string;
  code?: string;
  description?: string | null;
  is_active?: boolean;
  order_index?: number;
}

type RuleFormData = Omit<GlobalSafetyRuleCreate, 'is_active' | 'order_index'> & {
  is_active?: boolean;
  order_index?: number;
};

export default function SafetyRulesPage() {
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);

  // Pagination
  const [page, setPage] = useState(0);
  const [rowsPerPage, setRowsPerPage] = useState(20);

  // Dialog
  const [openDialog, setOpenDialog] = useState(false);
  const [editingRule, setEditingRule] = useState<GlobalSafetyRule | null>(null);
  const [formData, setFormData] = useState<RuleFormData>({
    name: '',
    code: '',
    description: '',
    is_active: true,
    order_index: 0,
  });

  const { data: allRules = [] } = useSafetyRules(true);
  const [rules, setRules] = useState<GlobalSafetyRule[]>([]);
  const [total, setTotal] = useState(0);

  const loadRules = useCallback(async () => {
    try {
      setLoading(true);
      setError(null);
      const data = await getSafetyRules({ skip: page * rowsPerPage, limit: rowsPerPage });
      setRules(data);
      setTotal(data.length);
    } catch (err: unknown) {
      setError(err instanceof Error ? err.message : 'Ошибка загрузки правил');
    } finally {
      setLoading(false);
    }
  }, [page, rowsPerPage]);

  useEffect(() => {
    loadRules();
  }, [loadRules]);

  useRefreshOnFocus(loadRules);

  const handleOpenCreate = () => {
    setEditingRule(null);
    setFormData({
      name: '',
      code: '',
      description: '',
      is_active: true,
      order_index: allRules.length,
    });
    setOpenDialog(true);
  };

  const handleOpenEdit = (rule: GlobalSafetyRule) => {
    setEditingRule(rule);
    setFormData({
      name: rule.name,
      code: rule.code,
      description: rule.description || '',
      is_active: rule.is_active,
      order_index: rule.order_index,
    });
    setOpenDialog(true);
  };

  const handleClose = () => {
    setOpenDialog(false);
    setEditingRule(null);
  };

  const handleSave = async () => {
    if (!formData.name.trim() || !formData.code.trim()) {
      setError('Заполните название и код правила');
      return;
    }
    setError(null);
    setSaving(true);

    try {
      if (editingRule) {
        const updateData: GlobalSafetyRuleUpdate = {
          name: formData.name.trim(),
          code: formData.code.trim(),
          description: formData.description?.trim() || undefined,
          is_active: formData.is_active,
          order_index: formData.order_index,
        };
        await updateSafetyRule(editingRule.id, updateData);
        setSuccess('Правило обновлено');
      } else {
        const createData: GlobalSafetyRuleCreate = {
          name: formData.name.trim(),
          code: formData.code.trim(),
          description: formData.description?.trim() || undefined,
          is_active: formData.is_active,
          order_index: formData.order_index,
        };
        await createSafetyRule(createData);
        setSuccess('Правило создано');
      }
      handleClose();
      // Reload
      const refreshed = await getSafetyRules({ limit: 100 });
      setRules(refreshed);
      setTotal(refreshed.length);
    } catch (err: unknown) {
      setError(err instanceof Error ? err.message : 'Ошибка сохранения');
    } finally {
      setSaving(false);
    }
  };

  const handleDelete = async (rule: GlobalSafetyRule) => {
    if (!window.confirm(`Удалить правило "${rule.name}"?`)) return;
    try {
      await deleteSafetyRule(rule.id);
      setRules(rules.filter((r) => r.id !== rule.id));
      setSuccess('Правило удалено');
    } catch (err: unknown) {
      setError(err instanceof Error ? err.message : 'Ошибка удаления');
    }
  };

  return (
    <Box>
      <Box
        sx={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: 2,
          mb: 3,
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
            <GppMaybeIcon sx={{ fontSize: 26 }} />
          </Box>
          <Box>
            <Typography variant="h5" sx={{ fontWeight: 700, color: '#fff' }}>
              Ключевые правила безопасности
            </Typography>
            <Typography variant="body2" sx={{ color: 'rgba(255,255,255,0.85)' }}>
              Правила, нарушение которых требует остановки работ.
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
          Добавить правило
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
        {loading ? (
          <Box sx={{ display: 'flex', justifyContent: 'center', p: 4 }}>
            <CircularProgress />
          </Box>
        ) : (
          <TableContainer>
            <Table>
              <TableHead>
                <TableRow>
                  <TableCell>Название</TableCell>
                  <TableCell>Код</TableCell>
                  <TableCell>Описание</TableCell>
                  <TableCell align="center">Порядок</TableCell>
                  <TableCell align="center">Статус</TableCell>
                  <TableCell align="right">Действия</TableCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {rules.map((r) => (
                  <TableRow key={r.id} hover>
                    <TableCell>
                      <Typography variant="body2" sx={{ fontWeight: 500 }}>
                        {r.name}
                      </Typography>
                    </TableCell>
                    <TableCell>
                      <Chip label={r.code} size="small" variant="outlined" color="primary" />
                    </TableCell>
                    <TableCell>
                      <Typography variant="body2" color="text.secondary" sx={{ maxWidth: 300, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                        {r.description || '—'}
                      </Typography>
                    </TableCell>
                    <TableCell align="center">{r.order_index}</TableCell>
                    <TableCell align="center">
                      <Chip
                        label={r.is_active ? 'Активно' : 'Неактивно'}
                        size="small"
                        color={r.is_active ? 'success' : 'default'}
                      />
                    </TableCell>
                    <TableCell align="right">
                      <Tooltip title="Редактировать">
                        <IconButton size="small" onClick={() => handleOpenEdit(r)}>
                          <EditIcon fontSize="small" />
                        </IconButton>
                      </Tooltip>
                      <Tooltip title="Удалить">
                        <IconButton size="small" color="error" onClick={() => handleDelete(r)}>
                          <DeleteIcon fontSize="small" />
                        </IconButton>
                      </Tooltip>
                    </TableCell>
                  </TableRow>
                ))}
                {rules.length === 0 && (
                  <TableRow>
                    <TableCell colSpan={6} align="center">
                      <Typography variant="body2" color="text.secondary">
                        Правила безопасности не найдены
                      </Typography>
                    </TableCell>
                  </TableRow>
                )}
              </TableBody>
            </Table>
          </TableContainer>
        )}

        <TablePagination
          component="div"
          count={total}
          page={page}
          onPageChange={(_, newPage) => setPage(newPage)}
          rowsPerPage={rowsPerPage}
          onRowsPerPageChange={(e) => {
            setRowsPerPage(parseInt(e.target.value, 10));
            setPage(0);
          }}
          rowsPerPageOptions={[10, 20, 50]}
        />
      </Paper>

      {/* Dialog */}
      <Dialog open={openDialog} onClose={handleClose} maxWidth="sm" fullWidth>
        <DialogTitle>
          {editingRule ? 'Редактирование правила' : 'Новое правило'}
        </DialogTitle>
        <DialogContent>
          <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2, pt: 2 }}>
            <TextField
              fullWidth
              label="Название"
              value={formData.name}
              onChange={(e) => setFormData({ ...formData, name: e.target.value })}
              placeholder="Напр. Работа без страховки"
            />
            <TextField
              fullWidth
              label="Код (уникальный)"
              value={formData.code}
              onChange={(e) => setFormData({ ...formData, code: e.target.value })}
              placeholder="Напр. no_harness"
              helperText="Уникальный идентификатор на латинице для использования в коде"
            />
            <TextField
              fullWidth
              label="Описание"
              value={formData.description}
              onChange={(e) => setFormData({ ...formData, description: e.target.value })}
              multiline
              rows={3}
              placeholder="Подробное описание правила"
            />
            <TextField
              fullWidth
              type="number"
              label="Порядковый номер"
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
              label="Активно"
            />
          </Box>
        </DialogContent>
        <DialogActions>
          <Button onClick={handleClose}>Отмена</Button>
          <Button
            variant="contained"
            onClick={handleSave}
            disabled={saving || !formData.name.trim() || !formData.code.trim()}
          >
            {saving ? 'Сохранение...' : 'Сохранить'}
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
}
