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
} from '@mui/material';
import { Search as SearchIcon, Add as AddIcon, Visibility as VisibilityIcon } from '@mui/icons-material';
import { mockInspections, inspectionStatusMap, inspectionTypeMap } from '@/mock/inspection';
import StatusBadge from '@/components/StatusBadge';
import { useNavigate } from 'react-router-dom';

const statusOptions = ['all', ...Object.keys(inspectionStatusMap)];

export default function InspectionsPage() {
  const navigate = useNavigate();
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');

  const filtered = mockInspections.filter((insp) => {
    const matchesSearch =
      insp.title.toLowerCase().includes(search.toLowerCase()) ||
      insp.description.toLowerCase().includes(search.toLowerCase());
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
                      {insp.title}
                    </Typography>
                    <Typography variant="caption" color="text.secondary">
                      {insp.description.slice(0, 60)}...
                    </Typography>
                  </TableCell>
                  <TableCell>
                    <Chip label={inspectionTypeMap[insp.type]?.label || insp.type} size="small" variant="outlined" />
                  </TableCell>
                  <TableCell>
                    <StatusBadge status={insp.status} />
                  </TableCell>
                  <TableCell>
                    <Typography variant="body2" color="text.secondary">
                      {new Date(insp.scheduled_date).toLocaleDateString('ru-RU')}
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
                    {insp.violations_count > 0 ? (
                      <Chip
                        label={insp.violations_count}
                        size="small"
                        color={insp.violations_count > 3 ? 'error' : 'warning'}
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
            </TableBody>
          </Table>
        </TableContainer>
        {filtered.length === 0 && (
          <Box sx={{ p: 4, textAlign: 'center' }}>
            <Typography variant="body1" color="text.secondary">
              Инспекции не найдены
            </Typography>
          </Box>
        )}
      </Paper>
    </Box>
  );
}
