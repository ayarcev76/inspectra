import { useState, useEffect, useCallback } from 'react';
import {
  Grid,
  Paper,
  Typography,
  Box,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  LinearProgress,
  Chip,
  Card,
  CardContent,
  Divider,
  CircularProgress,
  Alert,
} from '@mui/material';
import {
  Assessment,
  Warning,
  CheckCircle,
  TrendingUp,
} from '@mui/icons-material';
import { getInspections } from '@/api/inspections';
import { getEnterprises, getDepartments } from '@/api/platforms';
import { Inspection } from '@/types/inspection';
import StatusBadge from '@/components/StatusBadge';
import { useNavigate } from 'react-router-dom';

interface DashboardStats {
  totalInspections: number;
  inProgress: number;
  completed: number;
  violations: number;
  complianceScore: number;
  recentInspections: Inspection[];
}

const defaultStats: DashboardStats = {
  totalInspections: 0,
  inProgress: 0,
  completed: 0,
  violations: 0,
  complianceScore: 0,
  recentInspections: [],
};

const statCards = [
  {
    title: 'Всего инспекций',
    key: 'totalInspections' as const,
    icon: <Assessment />,
    color: '#1976d2',
    delta: 'За всё время',
  },
  {
    title: 'В процессе',
    key: 'inProgress' as const,
    icon: <TrendingUp />,
    color: '#f9a825',
    delta: 'Активные',
  },
  {
    title: 'Завершены',
    key: 'completed' as const,
    icon: <CheckCircle />,
    color: '#43a047',
    delta: 'Успешные',
  },
  {
    title: 'Нарушения',
    key: 'violations' as const,
    icon: <Warning />,
    color: '#e53935',
    delta: 'Требуют внимания',
  },
];

export default function DashboardPage() {
  const navigate = useNavigate();
  const [stats, setStats] = useState<DashboardStats>(defaultStats);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadDashboard = useCallback(async () => {
    try {
      setLoading(true);
      setError(null);
      const [inspections] = await Promise.all([
        getInspections({ limit: 100 }),
      ]);

      const total = inspections.length;
      const inProgress = inspections.filter((i) => i.status === 'in_progress').length;
      const completed = inspections.filter((i) => i.status === 'completed' || i.status === 'submitted').length;

      // Estimate violations from inspection items (backend provides this data)
      const violations = (inspections as any[]).reduce((sum, insp) => sum + ((insp as any).violations_count || 0), 0);

      // Compliance score — average of completed inspections with scores
      const scored = inspections.filter((i) => (i as any).score != null);
      const avgScore = scored.length > 0
        ? Math.round(scored.reduce((sum, i) => sum + ((i as any).score, 0), 0) / scored.length)
        : 0;

      setStats({
        totalInspections: total,
        inProgress,
        completed,
        violations,
        complianceScore: avgScore,
        recentInspections: inspections.slice(0, 5),
      });
    } catch (err: unknown) {
      const message = err instanceof Error ? err.message : 'Ошибка загрузки дашборда';
      setError(message);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadDashboard();
  }, [loadDashboard]);

  return (
    <Box>
      <Typography variant="h5" sx={{ fontWeight: 600, mb: 3 }}>
        Дашборд
      </Typography>

      {error && (
        <Alert severity="error" sx={{ mb: 3 }}>
          {error}
        </Alert>
      )}

      <Grid container spacing={3} sx={{ mb: 3 }}>
        {loading ? (
          <Grid item xs={12}>
            <Box sx={{ display: 'flex', justifyContent: 'center', p: 4 }}>
              <CircularProgress />
            </Box>
          </Grid>
        ) : (
          statCards.map((card) => (
            <Grid item xs={12} sm={6} md={3} key={card.title}>
              <Card
                sx={{
                  height: '100%',
                  background: `linear-gradient(135deg, white 0%, ${card.color}08 100%)`,
                  borderRadius: 2,
                }}
              >
                <CardContent>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5, mb: 1 }}>
                    <Box
                      sx={{
                        width: 40,
                        height: 40,
                        borderRadius: 1,
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        backgroundColor: `${card.color}20`,
                        color: card.color,
                      }}
                    >
                      {card.icon}
                    </Box>
                    <Typography variant="body2" color="text.secondary">
                      {card.title}
                    </Typography>
                  </Box>
                  <Typography variant="h4" sx={{ fontWeight: 700, mb: 0.5 }}>
                    {card.key === 'complianceScore'
                      ? `${stats.complianceScore}%`
                      : stats[card.key]}
                  </Typography>
                  <Typography variant="caption" color="text.secondary">
                    {card.delta}
                  </Typography>
                </CardContent>
              </Card>
            </Grid>
          ))
        )}
      </Grid>

      <Grid container spacing={3}>
        <Grid item xs={12} md={8}>
          <Paper sx={{ borderRadius: 2, overflow: 'hidden' }}>
            <Box sx={{ px: 2, py: 2, display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Последние инспекции
              </Typography>
              <Chip
                label="Все инспекции"
                size="small"
                clickable
                onClick={() => navigate('/inspections')}
                sx={{ cursor: 'pointer' }}
              />
            </Box>
            <Divider />
            <TableContainer>
              <Table size="small">
                <TableHead>
                  <TableRow>
                    <TableCell>Название</TableCell>
                    <TableCell>Статус</TableCell>
                    <TableCell>Дата</TableCell>
                    <TableCell align="right">Балл</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {stats.recentInspections.map((inspection) => (
                    <TableRow
                      key={inspection.id}
                      hover
                      onClick={() => navigate(`/inspections/${inspection.id}`)}
                      sx={{ cursor: 'pointer' }}
                    >
                      <TableCell>
                        <Typography variant="body2" sx={{ fontWeight: 500 }}>
                          {inspection.title || 'Без названия'}
                        </Typography>
                      </TableCell>
                      <TableCell>
                        <StatusBadge status={inspection.status} />
                      </TableCell>
                      <TableCell>
                        <Typography variant="body2" color="text.secondary">
                          {inspection.started_at
                            ? new Date(inspection.started_at).toLocaleDateString('ru-RU')
                            : '—'}
                        </Typography>
                      </TableCell>
                      <TableCell align="right">
                        {(inspection as any).score != null ? (
                          <Typography
                            variant="body2"
                            sx={{
                              fontWeight: 600,
                              color:
                                (inspection as any).score >= 85
                                  ? 'success.main'
                                  : (inspection as any).score >= 60
                                    ? 'warning.main'
                                    : 'error.main',
                            }}
                          >
                            {(inspection as any).score}%
                          </Typography>
                        ) : (
                          <Typography variant="body2" color="text.disabled">
                            —
                          </Typography>
                        )}
                      </TableCell>
                    </TableRow>
                  ))}
                  {stats.recentInspections.length === 0 && (
                    <TableRow>
                      <TableCell colSpan={4} align="center">
                        <Typography variant="body2" color="text.secondary">
                          Нет данных
                        </Typography>
                      </TableCell>
                    </TableRow>
                  )}
                </TableBody>
              </Table>
            </TableContainer>
          </Paper>
        </Grid>

        <Grid item xs={12} md={4}>
          <Paper sx={{ borderRadius: 2, p: 2 }}>
            <Typography variant="h6" sx={{ fontWeight: 600, mb: 2 }}>
              Статус инспекций
            </Typography>
            <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
              {[
                { label: 'Черновик', key: 'draft', color: '#9e9e9e' },
                { label: 'В процессе', key: 'in_progress', color: '#f9a825' },
                { label: 'Завершена', key: 'completed', color: '#43a047' },
                { label: 'Отправлена', key: 'submitted', color: '#1976d2' },
              ].map((item) => {
                const count = stats.recentInspections.filter((i) => i.status === item.key).length;
                const percentage = stats.recentInspections.length > 0
                  ? Math.round((count / stats.recentInspections.length) * 100)
                  : 0;
                return (
                  <Box key={item.key}>
                    <Box sx={{ display: 'flex', justifyContent: 'space-between', mb: 0.5 }}>
                      <Typography variant="body2">{item.label}</Typography>
                      <Typography variant="body2" sx={{ fontWeight: 600 }}>
                        {count} ({percentage}%)
                      </Typography>
                    </Box>
                    <LinearProgress
                      variant="determinate"
                      value={percentage}
                      sx={{
                        height: 8,
                        borderRadius: 4,
                        backgroundColor: '#e0e0e0',
                        '& .MuiLinearProgress-bar': {
                          backgroundColor: item.color,
                        },
                      }}
                    />
                  </Box>
                );
              })}
            </Box>
          </Paper>
        </Grid>
      </Grid>
    </Box>
  );
}
