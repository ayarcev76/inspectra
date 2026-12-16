import { useDashboard } from '@/hooks/useDashboard';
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
} from '@mui/material';
import {
  Assessment,
  Warning,
  CheckCircle,
  TrendingUp,
} from '@mui/icons-material';
import StatusBadge from '@/components/StatusBadge';
import PageHeader from '@/components/PageHeader';
import {
  Dashboard as DashboardIcon,
} from '@mui/icons-material';
import { useNavigate } from 'react-router-dom';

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
  const { data: stats, isLoading, error } = useDashboard();

  return (
    <Box>
      <PageHeader
        icon={<DashboardIcon sx={{ fontSize: 32 }} />}
        title="Дашборд"
        subtitle="Сводка по инспекциям и состоянию производственной безопасности."
      />

      {isLoading && (
        <Box sx={{ display: 'flex', justifyContent: 'center', mb: 3 }}>
          <CircularProgress />
        </Box>
      )}

      {error && (
        <Typography variant="body2" color="error">
          Ошибка загрузки дашборда
        </Typography>
      )}

      {!isLoading && stats && (
        <>
          <Grid container spacing={3} sx={{ mb: 3 }}>
            {statCards.map((card) => (
              <Grid item xs={12} sm={6} md={3} key={card.title}>
                <Card
                  sx={{
                    height: '100%',
                    background: `linear-gradient(135deg, white 0%, ${card.color}08 100%)`,
                    borderRadius: 3,
                    boxShadow: '0 2px 20px rgba(0,0,0,0.08)',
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
                      {(card.key as string) === 'complianceScore'
                        ? `${(stats as any).complianceScore}%`
                        : stats[card.key]}
                    </Typography>
                    <Typography variant="caption" color="text.secondary">
                      {card.delta}
                    </Typography>
                  </CardContent>
                </Card>
              </Grid>
            ))}
          </Grid>

          <Grid container spacing={3}>
            <Grid item xs={12} md={8}>
              <Paper sx={{ borderRadius: 3, overflow: 'hidden', boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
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
                        <TableCell>Номер</TableCell>
                        <TableCell>Дата</TableCell>
                        <TableCell>Статус</TableCell>
                        <TableCell align="right">Оценка</TableCell>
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
                            <Typography variant="body2" sx={{ fontWeight: 500, fontFamily: 'monospace' }}>
                              {(inspection as any).inspection_no || '—'}
                            </Typography>
                          </TableCell>
                          <TableCell>
                            <Typography variant="body2" color="text.secondary">
                              {inspection.created_at
                                ? new Date(inspection.created_at).toLocaleDateString('ru-RU')
                                : '—'}
                            </Typography>
                          </TableCell>
                          <TableCell>
                            <StatusBadge status={inspection.status} />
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
              <Paper sx={{ borderRadius: 3, p: 2, boxShadow: '0 2px 20px rgba(0,0,0,0.08)' }}>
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
                    const count = stats.statusCounts[item.key] ?? 0;
                    const totalByStatus = Object.values(stats.statusCounts).reduce(
                      (sum, value) => sum + value,
                      0
                    );
                    const percentage = totalByStatus > 0
                      ? Math.round((count / totalByStatus) * 100)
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

          <Paper
            sx={{
              mt: 3,
              borderRadius: 3,
              overflow: 'hidden',
              boxShadow: '0 2px 20px rgba(0,0,0,0.08)',
            }}
          >
            <Box sx={{ px: 2.5, py: 2 }}>
              <Typography variant="h6" sx={{ fontWeight: 600 }}>
                Рейтинг подрядных организаций
              </Typography>
              <Typography variant="caption" color="text.secondary">
                Рейтинг = количество инспекций подрядчика / количество нарушений × 100%
              </Typography>
            </Box>
            <Divider />
            <TableContainer>
              <Table size="small">
                <TableHead>
                  <TableRow>
                    <TableCell>Подрядная организация</TableCell>
                    <TableCell align="right">Инспекций</TableCell>
                    <TableCell align="right">Нарушений</TableCell>
                    <TableCell align="right">Рейтинг</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {stats.contractorRatings.map((contractor) => (
                    <TableRow key={contractor.id} hover>
                      <TableCell>
                        <Typography variant="body2" sx={{ fontWeight: 600 }}>
                          {contractor.name}
                        </Typography>
                      </TableCell>
                      <TableCell align="right">{contractor.inspections_count}</TableCell>
                      <TableCell align="right">{contractor.violations_count}</TableCell>
                      <TableCell align="right">
                        <Typography
                          variant="body2"
                          sx={{
                            fontWeight: 700,
                            color:
                              contractor.rating >= 100
                                ? 'success.main'
                                : contractor.rating >= 50
                                  ? 'warning.main'
                                  : 'error.main',
                          }}
                        >
                          {Number.isInteger(contractor.rating)
                            ? contractor.rating
                            : contractor.rating.toFixed(1)}
                          %
                        </Typography>
                      </TableCell>
                    </TableRow>
                  ))}
                  {stats.contractorRatings.length === 0 && (
                    <TableRow>
                      <TableCell colSpan={4} align="center">
                        <Typography variant="body2" color="text.secondary">
                          Нет данных по подрядным организациям
                        </Typography>
                      </TableCell>
                    </TableRow>
                  )}
                </TableBody>
              </Table>
            </TableContainer>
          </Paper>
        </>
      )}
    </Box>
  );
}
