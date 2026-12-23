import { useState, useEffect, useCallback } from 'react';
import { useNavigate } from 'react-router-dom';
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
  IconButton,
  Divider,
  CircularProgress,
  Alert,
  Tabs,
  Tab,
  Button,
  Tooltip,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
} from '@mui/material';
import {
  Search as SearchIcon,
  Visibility as VisibilityIcon,
  Edit as EditIcon,
  Add as AddIcon,
  Delete as DeleteIcon,
  ListAlt as ListAltIcon,
  CheckCircleOutline as ActivateIcon,
} from '@mui/icons-material';
import { getChecklists, deleteChecklist, activateChecklist } from '@/api/checklists';
import { getApiErrorMessage } from '@/api/client';
import type { Checklist } from '@/types/checklist';
import { useRefreshOnFocus } from '@/hooks/useRefreshOnFocus';
import SafetyRulesPage from './SafetyRulesPage';
import ChecklistTypesPage from './ChecklistTypesPage'; // v1.9
import PageHeader from '@/components/PageHeader';

type TabValue = 'checklists' | 'safety-rules' | 'types'; // rebuild

export default function ChecklistsPage() {
  const navigate = useNavigate();
  const [tab, setTab] = useState<TabValue>('checklists');
  const [checklists, setChecklists] = useState<Checklist[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [search, setSearch] = useState('');
  const [deleteTarget, setDeleteTarget] = useState<Checklist | null>(null);
  const [deleting, setDeleting] = useState(false);
  const [activatingId, setActivatingId] = useState<string | null>(null);

  const loadChecklists = useCallback(async () => {
    try {
      setLoading(true);
      setError(null);
      const data = await getChecklists({ limit: 100 });
      setChecklists(data);
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка загрузки чек-листов';
      setError(message);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadChecklists();
  }, [loadChecklists]);

  useRefreshOnFocus(loadChecklists);

  const handleConfirmDelete = async () => {
    if (!deleteTarget) return;
    setDeleting(true);
    setError(null);
    try {
      await deleteChecklist(deleteTarget.id);
      setDeleteTarget(null);
      await loadChecklists();
    } catch (err: unknown) {
      setError(getApiErrorMessage(err, 'Ошибка удаления шаблона'));
    } finally {
      setDeleting(false);
    }
  };

  const handleActivate = async (cl: Checklist) => {
    setActivatingId(cl.id);
    setError(null);
    try {
      await activateChecklist(cl.id);
      await loadChecklists();
    } catch (err: unknown) {
      setError(getApiErrorMessage(err, 'Ошибка активации шаблона'));
    } finally {
      setActivatingId(null);
    }
  };

  const handleTabChange = (_: React.ChangeEvent<{}>, newValue: TabValue) => {
    setTab(newValue);
  };

  const filtered = checklists.filter((cl) =>
    cl.name.toLowerCase().includes(search.toLowerCase()) ||
    (cl.description || '').toLowerCase().includes(search.toLowerCase())
  );

  return (
    <Box>
      <PageHeader
        icon={<ListAltIcon sx={{ fontSize: 32 }} />}
        title="Чек-листы"
        subtitle="Шаблоны чек-листов, ключевые правила безопасности и типы работ."
      />

      <Box sx={{ backgroundColor: '#ffffff', borderRadius: 3, boxShadow: '0 2px 20px rgba(0,0,0,0.08)', px: 2, mb: 3 }}>
        <Tabs value={tab} onChange={handleTabChange} aria-label="checklists tabs">
          <Tab label="Чек-листы" value="checklists" />
          <Tab label="Ключевые правила" value="safety-rules" />
          <Tab label="Типы" value="types" />
        </Tabs>
      </Box>

      {error && (
        <Alert severity="error" sx={{ mb: 2 }}>
          {error}
        </Alert>
      )}

      {tab === 'checklists' && (
        <Paper sx={{ borderRadius: 3, overflow: 'hidden', boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
          <Box sx={{ px: 2, py: 2, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <TextField
              fullWidth
              placeholder="Поиск чек-листов..."
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              InputProps={{
                startAdornment: (
                  <InputAdornment position="start">
                    <SearchIcon color="action" />
                  </InputAdornment>
                ),
              }}
            />
            <Button
              variant="contained"
              startIcon={<AddIcon />}
              onClick={() => navigate('/checklists/new')}
              sx={{ ml: 2, whiteSpace: 'nowrap' }}
            >
              Создать чек-лист
            </Button>
          </Box>
          <Divider />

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
                    <TableCell>Тип</TableCell>
                    <TableCell align="center">Версия</TableCell>
                    <TableCell>Статус</TableCell>
                    <TableCell align="right">Действия</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {filtered.map((cl) => (
                    <TableRow key={cl.id} hover>
                      <TableCell>
                        <Typography variant="body2" sx={{ fontWeight: 500 }}>
                          {cl.name}
                        </Typography>
                        <Typography variant="caption" color="text.secondary">
                          {cl.description || '—'}
                        </Typography>
                      </TableCell>
                      <TableCell>
                        <Chip label={cl.type} size="small" variant="outlined" />
                      </TableCell>
                      <TableCell align="center">{cl.version}</TableCell>
                      <TableCell>
                        <Chip
                          label={cl.is_active ? 'Активный' : 'Неактивный'}
                          size="small"
                          color={cl.is_active ? 'success' : 'default'}
                        />
                      </TableCell>
                      <TableCell align="right">
                        <Tooltip title="Просмотр">
                          <IconButton size="small" onClick={() => navigate(`/checklists/${cl.id}`)}>
                            <VisibilityIcon fontSize="small" />
                          </IconButton>
                        </Tooltip>
                        <Tooltip title="Редактировать">
                          <IconButton size="small" onClick={() => navigate(`/checklists/${cl.id}/edit`)}>
                            <EditIcon fontSize="small" />
                          </IconButton>
                        </Tooltip>
                        {!cl.is_active && (
                          <Tooltip title="Сделать активным">
                            <span>
                              <IconButton
                                size="small"
                                color="success"
                                disabled={activatingId === cl.id}
                                onClick={() => handleActivate(cl)}
                              >
                                <ActivateIcon fontSize="small" />
                              </IconButton>
                            </span>
                          </Tooltip>
                        )}
                        <Tooltip title="Удалить">
                          <IconButton
                            size="small"
                            color="error"
                            onClick={() => setDeleteTarget(cl)}
                          >
                            <DeleteIcon fontSize="small" />
                          </IconButton>
                        </Tooltip>
                      </TableCell>
                    </TableRow>
                  ))}
                  {filtered.length === 0 && (
                    <TableRow>
                      <TableCell colSpan={5} align="center">
                        <Typography variant="body2" color="text.secondary">
                          Чек-листы не найдены
                        </Typography>
                      </TableCell>
                    </TableRow>
                  )}
                </TableBody>
              </Table>
            </TableContainer>
          )}
        </Paper>
      )}

      {tab === 'safety-rules' && <SafetyRulesPage />}

      {tab === 'types' && <ChecklistTypesPage />}

      <Dialog
        open={!!deleteTarget}
        onClose={() => (deleting ? undefined : setDeleteTarget(null))}
        maxWidth="sm"
        fullWidth
      >
        <DialogTitle>Удалить шаблон чек-листа?</DialogTitle>
        <DialogContent>
          <Typography>
            Шаблон «{deleteTarget?.name}» будет удалён целиком вместе с разделами
            и пунктами. Это действие нельзя отменить.
          </Typography>
        </DialogContent>
        <DialogActions>
          <Button
            onClick={() => setDeleteTarget(null)}
            disabled={deleting}
          >
            Отмена
          </Button>
          <Button
            onClick={handleConfirmDelete}
            variant="contained"
            color="error"
            disabled={deleting}
          >
            {deleting ? 'Удаление...' : 'Удалить'}
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
}
