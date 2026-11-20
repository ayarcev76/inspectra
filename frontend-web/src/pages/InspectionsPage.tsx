import { useState, useEffect, useCallback } from 'react';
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
  Alert,
} from '@mui/material';
import { Search as SearchIcon, Add as AddIcon, Visibility as VisibilityIcon } from '@mui/icons-material';
import { getInspections, deleteInspection } from '@/api/inspections';
import { Inspection } from '@/types/inspection';
import { useNavigate } from 'react-router-dom';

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
  const [inspections, setInspections] = useState<Inspection[]>([]);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadInspections = useCallback(async () => {
    try {
      setLoading(true);
      setError(null);
      const data = await getInspections({ limit: 100 });
      setInspections(data);
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка загрузки инспекций';
      setError(message);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadInspections();
  }, [loadInspections]);

  const filtered = inspections.filter((insp) => {
    const matchesSearch =
      insp.title?.toLowerCase().includes(search.toLowerCase()) ||
      insp.description?.toLowerCase().includes(search.toLowerCase());
    const matchesStatus = statusFilter === 'all' || insp.status === statusFilter;
    return matchesSearch && matchesStatus;
  });

  const handleStatusChange = (e: SelectChangeEvent) => {
    setStatusFilter(e.target.value);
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

      {error && (
        <Alert severity="error" sx={{ mb: 2 }}>
          {error}
        </Alert>
      )}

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
                  <TableCell>Статус</TableCell>
                  <TableCell>Дата</TableCell>
                  <TableCell align="right">Балл</TableCell>
                  <TableCell align="center">Нарушения</TableCell>
                  <TableCell align="right">Действия</TableCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {filtered.map((insp) => (
                  <TableRow key={insp.id} hover>
                    <TableCell>
                      <Typography variant="body2" sx={{ fontWeight: 500 }}>
                        {insp.title || 'Без названия'}
                      </Typography>
                      <Typography variant="caption" color="text.secondary">
                        {insp.description?.slice(0, 60) || '—'}...
                      </Typography>
                    </TableCell>
                    <TableCell>
                      <Chip
                        label={
                          (insp.checklist_types as string[] | undefined)?.[0]
                            ? inspectionTypeMap[(insp.checklist_types as string[])[0]]?.label
                            : '—'
                        }
                        size="small"
                        variant="outlined"
                      />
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
                        {insp.started_at
                          ? new Date(insp.started_at).toLocaleDateString('ru-RU')
                          : '—'}
                      </Typography>
                    </TableCell>
                    <TableCell align="right">
                      {insp.score != null ? (
                        <Typography
                          variant="body2"
                          sx={{
                            fontWeight: 600,
                            color:
                              insp.score >= 85
                                ? 'success.main'
                                : insp.score >= 60
                                  ? 'warning.main'
                                  : 'error.main',
                          }}
                        >
                          {insp.score}%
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
                    <TableCell align="right">
                      <IconButton size="small" onClick={() => navigate(`/inspections/${insp.id}`)}>
                        <VisibilityIcon fontSize="small" />
                      </IconButton>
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
    </Box>
  );
}
