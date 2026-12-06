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
} from '@mui/material';
import { Search as SearchIcon, Visibility as VisibilityIcon, Edit as EditIcon, Add as AddIcon } from '@mui/icons-material';
import { getChecklists, deleteChecklist } from '@/api/checklists';
import type { Checklist } from '@/types/checklist';
import SafetyRulesPage from './SafetyRulesPage';
import ChecklistTypesPage from './ChecklistTypesPage'; // v1.9

type TabValue = 'checklists' | 'safety-rules' | 'types'; // rebuild

export default function ChecklistsPage() {
  const navigate = useNavigate();
  const [tab, setTab] = useState<TabValue>('checklists');
  const [checklists, setChecklists] = useState<Checklist[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [search, setSearch] = useState('');

  const loadChecklists = useCallback(async () => {
    try {
      setLoading(true);
      setError(null);
      const data = await getChecklists({ limit: 100, is_active: true });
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

  const handleTabChange = (_: React.ChangeEvent<{}>, newValue: TabValue) => {
    setTab(newValue);
  };

  const filtered = checklists.filter((cl) =>
    cl.name.toLowerCase().includes(search.toLowerCase()) ||
    (cl.description || '').toLowerCase().includes(search.toLowerCase())
  );

  return (
    <Box>
      <Typography variant="h5" sx={{ fontWeight: 600, mb: 2 }}>
        Чек-листы
      </Typography>

      <Box sx={{ borderBottom: 1, borderColor: 'divider', mb: 3 }}>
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
        <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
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
    </Box>
  );
}
