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
  IconButton,
  Divider,
} from '@mui/material';
import { Search as SearchIcon, Visibility as VisibilityIcon } from '@mui/icons-material';

const mockChecklists = [
  { id: 'cl-001', name: 'Электрохозяйство', description: 'Проверка электрооборудования и систем электроснабжения', items_count: 24, category: 'Электробезопасность', status: 'active' },
  { id: 'cl-002', name: 'Пожарная безопасность', description: 'Системы пожаротушения, огнестойкие двери, эвакуационные пути', items_count: 32, category: 'Пожарная безопасность', status: 'active' },
  { id: 'cl-003', name: 'СИЗ и экипировка', description: 'Обеспечение работников средствами индивидуальной защиты', items_count: 18, category: 'Охрана труда', status: 'active' },
  { id: 'cl-004', name: 'Территориальный контроль', description: 'Ограждения, навигация, покрытие путей движения', items_count: 15, category: 'Территориальный контроль', status: 'inactive' },
  { id: 'cl-005', name: 'Работа на высоте', description: 'Страховочные системы, лестницы, подмости, леса', items_count: 28, category: 'Охрана труда', status: 'active' },
  { id: 'cl-006', name: 'Экологический контроль', description: 'Утилизация отходов, выбросы, сбросы', items_count: 20, category: 'Экология', status: 'active' },
];

export default function ChecklistsPage() {
  const [search, setSearch] = useState('');

  const filtered = mockChecklists.filter((cl) =>
    cl.name.toLowerCase().includes(search.toLowerCase()) ||
    cl.description.toLowerCase().includes(search.toLowerCase()) ||
    cl.category.toLowerCase().includes(search.toLowerCase())
  );

  return (
    <Box>
      <Typography variant="h5" sx={{ fontWeight: 600, mb: 3 }}>
        Чек-листы
      </Typography>

      <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
        <Box sx={{ px: 2, py: 2 }}>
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
        </Box>
        <Divider />
        <TableContainer>
          <Table>
            <TableHead>
              <TableRow>
                <TableCell>Название</TableCell>
                <TableCell>Категория</TableCell>
                <TableCell align="center">Вопросов</TableCell>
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
                      {cl.description}
                    </Typography>
                  </TableCell>
                  <TableCell>
                    <Chip label={cl.category} size="small" variant="outlined" />
                  </TableCell>
                  <TableCell align="center">{cl.items_count}</TableCell>
                  <TableCell>
                    <Chip
                      label={cl.status === 'active' ? 'Активный' : 'Неактивный'}
                      size="small"
                      color={cl.status === 'active' ? 'success' : 'default'}
                    />
                  </TableCell>
                  <TableCell align="right">
                    <IconButton size="small">
                      <VisibilityIcon fontSize="small" />
                    </IconButton>
                  </TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        </TableContainer>
      </Paper>
    </Box>
  );
}
