import React, { useState, useEffect, useMemo, useRef } from 'react';
import {
  Shield,
  ShieldCheck,
  Power,
  Copy,
  Check,
  Terminal,
  Settings,
  Trash2,
  RefreshCw,
  Info,
  ArrowUp,
  ArrowDown,
  Download,
  X,
  ExternalLink,
  Lock,
  Bell,
  User,
  AlertTriangle,
  Radio,
  Database,
  Calendar,
  Send,
  CheckCircle2,
  Activity,
  Sun,
  Moon,
  MessageCircle,
  ChevronRight,
  Wifi,
  Smartphone,
  ArrowLeft,
  Share2,
  Server,
  Infinity as InfinityIcon,
} from 'lucide-react';
import { onAuthStateChanged, User as FirebaseUser } from 'firebase/auth';
import { doc, onSnapshot } from 'firebase/firestore';
import { auth, db, handleFirestoreError, OperationType } from './firebase';
import { VpsAdminPanel } from './components/VpsAdminPanel';
import {
  buildSshUri,
  DEFAULT_SSH_DAYS,
  DEFAULT_SSH_HOST,
  DEFAULT_SSH_LIMIT,
  DEFAULT_SSH_PASS,
  DEFAULT_SSH_PAYLOAD,
  DEFAULT_SSH_PORT,
  DEFAULT_SSH_REMARK,
  DEFAULT_SSH_USER,
  DEFAULT_UDPGW_PORT,
  formatBytes as formatBytesUtil,
  generateDeviceId,
  SshPayloadConfig,
} from './utils/ssh';

export const APP_VERSION = '3.0.0';

// Custom Pro Rose Shield Emblem for XB TUNNEL
export const XbShield: React.FC<{
  size?: number;
  isGlowing?: boolean;
  isConnected?: boolean;
  className?: string;
}> = ({ size = 36, isGlowing = false, isConnected = false, className = '' }) => {
  return (
    <div
      className={`relative flex items-center justify-center rounded-full transition-shadow duration-300 ${
        isConnected
          ? 'shadow-[0_0_28px_rgba(16,185,129,0.5)]'
          : isGlowing
          ? 'shadow-[0_0_26px_rgba(236,72,153,0.5)]'
          : ''
      } ${className}`}
      style={{ width: size, height: size }}
    >
      <svg width={size} height={size} viewBox="0 0 100 100" fill="none" xmlns="http://www.w3.org/2000/svg">
        <defs>
          <linearGradient id="xbShieldGrad" x1="0%" y1="0%" x2="100%" y2="100%">
            <stop offset="0%" stopColor={isConnected ? '#34D399' : '#F472B6'} />
            <stop offset="55%" stopColor={isConnected ? '#10B981' : '#EC4899'} />
            <stop offset="100%" stopColor={isConnected ? '#059669' : '#BE185D'} />
          </linearGradient>
          <linearGradient id="xbBorderGrad" x1="50%" y1="0%" x2="50%" y2="100%">
            <stop offset="0%" stopColor={isConnected ? '#A7F3D0' : '#FBCFE8'} />
            <stop offset="100%" stopColor={isConnected ? '#059669' : '#EC4899'} />
          </linearGradient>
        </defs>
        <path
          d="M50 6 L88 22 C88 62 50 88 50 94 C50 88 12 62 12 22 Z"
          fill="url(#xbShieldGrad)"
          stroke="url(#xbBorderGrad)"
          strokeWidth="5"
          strokeLinejoin="round"
        />
        <path
          d="M35 50 L46 61 L67 39"
          stroke="white"
          strokeWidth="7.5"
          strokeLinecap="round"
          strokeLinejoin="round"
        />
      </svg>
    </div>
  );
};

// Web Audio sound synthesizer for alerts & chimes
const playChime = (type: 'alert' | 'success' | 'broadcast' = 'alert') => {
  try {
    const AudioCtx =
      window.AudioContext ||
      (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
    if (!AudioCtx) return;
    const ctx = new AudioCtx();
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.connect(gain);
    gain.connect(ctx.destination);

    if (type === 'broadcast') {
      osc.type = 'sine';
      osc.frequency.setValueAtTime(523.25, ctx.currentTime);
      osc.frequency.setValueAtTime(659.25, ctx.currentTime + 0.12);
      osc.frequency.setValueAtTime(783.99, ctx.currentTime + 0.24);
      gain.gain.setValueAtTime(0.16, ctx.currentTime);
      gain.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + 0.5);
      osc.start();
      osc.stop(ctx.currentTime + 0.5);
    } else if (type === 'alert') {
      osc.type = 'triangle';
      osc.frequency.setValueAtTime(440, ctx.currentTime);
      osc.frequency.setValueAtTime(880, ctx.currentTime + 0.15);
      gain.gain.setValueAtTime(0.18, ctx.currentTime);
      gain.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + 0.45);
      osc.start();
      osc.stop(ctx.currentTime + 0.45);
    } else {
      osc.type = 'sine';
      osc.frequency.setValueAtTime(587.33, ctx.currentTime);
      osc.frequency.setValueAtTime(880, ctx.currentTime + 0.1);
      gain.gain.setValueAtTime(0.14, ctx.currentTime);
      gain.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + 0.35);
      osc.start();
      osc.stop(ctx.currentTime + 0.35);
    }
  } catch {
    // Audio playback blocked before user gesture
  }
};

// Native Browser System Notification Dispatcher
const sendSystemNotification = async (title: string, body: string) => {
  try {
    if (!('Notification' in window)) return;
    if (Notification.permission === 'granted') {
      new Notification(title, { body });
    } else if (Notification.permission !== 'denied') {
      const perm = await Notification.requestPermission();
      if (perm === 'granted') {
        new Notification(title, { body });
      }
    }
  } catch (e) {
    console.error('System notification error:', e);
  }
};

interface AppNotificationItem {
  id: string;
  title: string;
  message: string;
  timestamp: string;
  type: 'consumption' | 'expiry' | 'broadcast' | 'system';
  isRead?: boolean;
}

interface UpdateManifest {
  currentVersion: string;
  minVersion: string;
  releaseDate: string;
  releaseNotes: string;
  downloadUrl: string;
  forceUpdate?: boolean;
}

interface BroadcastPayload {
  id: string;
  timestamp: string;
  priority?: string;
  title: string;
  message: string;
  actionLabel?: string;
  actionUrl?: string;
}

type NavTab = 'panel' | 'dashboard' | 'logs' | 'broadcast' | 'hotspot';

// Live SVG Dual-Line Traffic Chart (Pro Rose + Emerald)
const TrafficChart: React.FC<{
  uploadSeries: number[];
  downloadSeries: number[];
  isConnected: boolean;
}> = ({ uploadSeries, downloadSeries, isConnected }) => {
  const width = 520;
  const height = 112;
  const maxVal = Math.max(250, ...uploadSeries, ...downloadSeries);

  const buildPoints = (series: number[]) => {
    if (series.length < 2) return '';
    return series
      .map((val, idx) => {
        const x = (idx / (series.length - 1)) * width;
        const y = height - Math.max(4, (val / maxVal) * (height - 14));
        return `${x.toFixed(1)},${y.toFixed(1)}`;
      })
      .join(' ');
  };

  const buildArea = (series: number[]) => {
    if (series.length < 2) return '';
    const pts = buildPoints(series);
    return `0,${height} ${pts} ${width},${height}`;
  };

  const downPoints = buildPoints(downloadSeries);
  const upPoints = buildPoints(uploadSeries);

  return (
    <div className="relative w-full h-28 rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35 overflow-hidden">
      <svg
        viewBox={`0 0 ${width} ${height}`}
        preserveAspectRatio="none"
        className="w-full h-full"
        aria-label="Graphique de bande passante SSH en temps réel"
      >
        <defs>
          <linearGradient id="downGrad" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor="#EC4899" stopOpacity="0.32" />
            <stop offset="100%" stopColor="#EC4899" stopOpacity="0.0" />
          </linearGradient>
          <linearGradient id="upGrad" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor="#10B981" stopOpacity="0.24" />
            <stop offset="100%" stopColor="#10B981" stopOpacity="0.0" />
          </linearGradient>
        </defs>

        <line
          x1="0"
          y1={height * 0.33}
          x2={width}
          y2={height * 0.33}
          stroke="currentColor"
          className="text-pink-200/70 dark:text-pink-950/60"
          strokeDasharray="3 4"
        />
        <line
          x1="0"
          y1={height * 0.66}
          x2={width}
          y2={height * 0.66}
          stroke="currentColor"
          className="text-pink-200/70 dark:text-pink-950/60"
          strokeDasharray="3 4"
        />

        {downloadSeries.length >= 2 && (
          <>
            <polygon points={buildArea(downloadSeries)} fill="url(#downGrad)" />
            <polyline
              fill="none"
              stroke="#EC4899"
              strokeWidth="2.2"
              strokeLinecap="round"
              strokeLinejoin="round"
              points={downPoints}
            />
          </>
        )}

        {uploadSeries.length >= 2 && (
          <>
            <polygon points={buildArea(uploadSeries)} fill="url(#upGrad)" />
            <polyline
              fill="none"
              stroke="#10B981"
              strokeWidth="1.8"
              strokeLinecap="round"
              strokeLinejoin="round"
              points={upPoints}
            />
          </>
        )}
      </svg>

      {!isConnected && downloadSeries.every((v) => v === 0) && (
        <div className="absolute inset-0 flex items-center justify-center pointer-events-none">
          <span className="text-xs text-slate-400 dark:text-slate-500">
            Les courbes SSH - Payload s'affichent dès l'ouverture du tunnel
          </span>
        </div>
      )}
    </div>
  );
};

export default function App() {
  // Theme State (Obsidian Pro Rose by default, switchable to Pearl Rose)
  const [isDark, setIsDark] = useState<boolean>(() => {
    const saved = localStorage.getItem('xb_theme_dark');
    return saved !== null ? saved === 'true' : true;
  });

  useEffect(() => {
    document.documentElement.classList.toggle('dark', isDark);
    localStorage.setItem('xb_theme_dark', String(isDark));
  }, [isDark]);

  // Active Navigation Tab
  const [activeTab, setActiveTab] = useState<NavTab>('dashboard');

  // Firebase Auth State (for Admin VPS Panel)
  const [firebaseUser, setFirebaseUser] = useState<FirebaseUser | null>(null);
  const [authReady, setAuthReady] = useState<boolean>(false);
  const [panelSyncStatus, setPanelSyncStatus] = useState<'waiting' | 'active' | 'suspended'>('waiting');
  const [serverRevision, setServerRevision] = useState<number>(() => {
    const saved = localStorage.getItem('xb_server_rev');
    return saved ? parseInt(saved, 10) || 1 : 1;
  });
  const [serverUpdateNotice, setServerUpdateNotice] = useState<string | null>(null);

  // User Profile State (synced automatically from Panel or optional)
  const [userName, setUserName] = useState<string>(() => {
    return localStorage.getItem('xb_user_name') || 'Client XB';
  });

  // Subscription & Expiration
  const [expiryDate, setExpiryDate] = useState<string>(() => {
    return localStorage.getItem('xb_expiry_date') || '';
  });
  // 0 = Ilimitado
  const [totalQuotaGb, setTotalQuotaGb] = useState<number>(() => {
    const saved = localStorage.getItem('xb_total_quota_gb');
    return saved !== null ? parseFloat(saved) : 0;
  });

  // VPN State — Locked & Provisioned Exclusively via Admin Control Panel
  const [isConnected, setIsConnected] = useState(false);
  const [isConnecting, setIsConnecting] = useState(false);
  const [statusText, setStatusText] = useState<'Déconnecté' | 'Connexion...' | 'Protégé'>('Déconnecté');
  const [config, setConfig] = useState<SshPayloadConfig | null>(() => {
    const saved = localStorage.getItem('xb_saved_ssh_config');
    if (saved) {
      try {
        const parsed = JSON.parse(saved) as SshPayloadConfig;
        return { ...parsed, isLocked: true };
      } catch {
        return null;
      }
    }
    return null;
  });

  const isConnectedRef = useRef(isConnected);
  const isConnectingRef = useRef(isConnecting);
  useEffect(() => {
    isConnectedRef.current = isConnected;
    isConnectingRef.current = isConnecting;
  }, [isConnected, isConnecting]);

  const [pingLatency, setPingLatency] = useState<number | null>(null);
  const [isPinging, setIsPinging] = useState(false);
  const [sessionSeconds, setSessionSeconds] = useState<number>(0);

  // Telemetry & Data Consumption Tracking
  const [uploadSpeed, setUploadSpeed] = useState<number>(0);
  const [downloadSpeed, setDownloadSpeed] = useState<number>(0);
  const [uploadSeries, setUploadSeries] = useState<number[]>(Array(32).fill(0));
  const [downloadSeries, setDownloadSeries] = useState<number[]>(Array(32).fill(0));
  const [totalTrafficBytes, setTotalTrafficBytes] = useState<number>(() => {
    const saved = localStorage.getItem('xb_traffic_bytes');
    return saved ? parseInt(saved, 10) : 0;
  });

  const [lastMilestone200Mb, setLastMilestone200Mb] = useState<number>(() => {
    const saved = localStorage.getItem('xb_last_milestone_200mb');
    return saved ? parseInt(saved, 10) : 0;
  });

  // Modals State
  const [consumptionAlertData, setConsumptionAlertData] = useState<{
    consumedMb: number;
    remainingGb: string;
    remainingMb: string;
  } | null>(null);

  const [expiryAlertData, setExpiryAlertData] = useState<{
    daysRemaining: number;
    expiryDateFormatted: string;
  } | null>(null);

  const [availableUpdate, setAvailableUpdate] = useState<UpdateManifest | null>(null);
  const [showUpdateModal, setShowUpdateModal] = useState<boolean>(false);

  const [activeBroadcast, setActiveBroadcast] = useState<BroadcastPayload | null>(null);
  const [showBroadcastModal, setShowBroadcastModal] = useState<boolean>(false);

  const [notifications, setNotifications] = useState<AppNotificationItem[]>([]);
  const [showNotificationDrawer, setShowNotificationDrawer] = useState<boolean>(false);

  // Persistent Installation ID (XB-XXXX-XXXX)
  const [installationId] = useState<string>(() => {
    const saved = localStorage.getItem('xb_installation_id');
    if (saved) return saved;
    const id = generateDeviceId();
    localStorage.setItem('xb_installation_id', id);
    return id;
  });
  const [copiedId, setCopiedId] = useState(false);

  // Logs (never expose raw server host/user/pass/payload)
  const [logs, setLogs] = useState<string[]>([
    `[${new Date().toLocaleTimeString()}] XB TUNNEL Pro v${APP_VERSION} initialisé`,
    `[${new Date().toLocaleTimeString()}] Client prêt — Activation & serveur gérés par le Panel Admin`,
  ]);
  const [logFilter, setLogFilter] = useState<'all' | 'alerts' | 'tunnel'>('all');

  // Settings & Toast
  const [showSettings, setShowSettings] = useState(false);
  const [snackMessage, setSnackMessage] = useState<string | null>(null);

  // Broadcast Simulator State
  const [adminSimTitle, setAdminSimTitle] = useState('XB TUNNEL Pro • Maintenance SSH');
  const [adminSimMessage, setAdminSimMessage] = useState(
    'Mise à jour automatique du serveur SSH. Reconnexion instantanée garantie.'
  );

  // Hotspot VPN Sharing State
  const [hotspotEnabled, setHotspotEnabled] = useState<boolean>(() => {
    return localStorage.getItem('xb_hotspot_enabled') === 'true';
  });
  const [hotspotIp, setHotspotIp] = useState<string>(() => {
    return localStorage.getItem('xb_hotspot_ip') || '192.168.43.1';
  });
  const [hotspotPort, setHotspotPort] = useState<string>(() => {
    return localStorage.getItem('xb_hotspot_port') || '8080';
  });
  const [hotspotProtocol, setHotspotProtocol] = useState<'HTTP' | 'SOCKS5'>(() => {
    const saved = localStorage.getItem('xb_hotspot_proto');
    return saved === 'SOCKS5' ? 'SOCKS5' : 'HTTP';
  });
  const [hotspotRelayedBytes, setHotspotRelayedBytes] = useState<number>(() => {
    const saved = localStorage.getItem('xb_hotspot_bytes');
    return saved ? parseInt(saved, 10) || 0 : 0;
  });
  const [copiedHotspotField, setCopiedHotspotField] = useState<string | null>(null);

  const showToast = (msg: string) => {
    setSnackMessage(msg);
    setTimeout(() => {
      setSnackMessage((curr) => (curr === msg ? null : curr));
    }, 4000);
  };

  const addLog = (msg: string) => {
    const time = new Date().toLocaleTimeString();
    setLogs((prev) => [`[${time}] ${msg}`, ...prev.slice(0, 80)]);
  };

  const pushNotification = (item: Omit<AppNotificationItem, 'id' | 'timestamp'>) => {
    const newItem: AppNotificationItem = {
      ...item,
      id: `notif-${Date.now()}-${Math.random().toString(36).slice(2, 6)}`,
      timestamp: new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }),
      isRead: false,
    };
    setNotifications((prev) => [newItem, ...prev.slice(0, 25)]);
  };

  // 0. Firebase Auth listener
  useEffect(() => {
    const unsub = onAuthStateChanged(auth, (u) => {
      setFirebaseUser(u);
      setAuthReady(true);
    });
    return () => unsub();
  }, []);

  // 1. Initial notification permission check
  useEffect(() => {
    if ('Notification' in window && Notification.permission === 'default') {
      const timer = setTimeout(() => {
        Notification.requestPermission().catch(() => {});
      }, 2500);
      return () => clearTimeout(timer);
    }
  }, []);

  // 2. Daily Expiration Check (only when account has been activated with expiryDate)
  useEffect(() => {
    if (!expiryDate || panelSyncStatus !== 'active') return;

    const checkDailyExpiration = () => {
      const todayStr = new Date().toISOString().split('T')[0];
      const lastCheckDay = localStorage.getItem('xb_last_expiry_alert_day');

      const expiry = new Date(expiryDate);
      if (isNaN(expiry.getTime())) return;
      const now = new Date();
      const diffTime = expiry.getTime() - now.getTime();
      const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));

      if (lastCheckDay !== todayStr) {
        localStorage.setItem('xb_last_expiry_alert_day', todayStr);

        let expiryMsg = '';
        if (diffDays <= 0) {
          expiryMsg = `Cher ${userName}, votre compte SSH XB TUNNEL a expiré. Contactez l'administrateur pour renouveler votre accès.`;
        } else if (diffDays <= 5) {
          expiryMsg = `Cher ${userName}, votre compte SSH XB TUNNEL expire dans ${diffDays} jour(s) (${expiry.toLocaleDateString('fr-FR')}).`;
        } else {
          expiryMsg = `Cher ${userName}, votre forfait XB TUNNEL expire le ${expiry.toLocaleDateString('fr-FR')} (dans ${diffDays} jours).`;
        }

        sendSystemNotification('XB TUNNEL • Rappel d’expiration', expiryMsg);
        playChime('alert');

        pushNotification({
          title: 'Rappel d’expiration SSH',
          message: expiryMsg,
          type: 'expiry',
        });

        if (diffDays <= 5) {
          setExpiryAlertData({
            daysRemaining: diffDays,
            expiryDateFormatted: expiry.toLocaleDateString('fr-FR'),
          });
        }
      }
    };

    checkDailyExpiration();
    const interval = setInterval(checkDailyExpiration, 60000 * 60);
    return () => clearInterval(interval);
  }, [userName, expiryDate, panelSyncStatus]);

  // 3. Remote Check: Broadcast & App Updates
  const isVersionGreater = (vA: string, vB: string) => {
    const partsA = vA.split('.').map((n) => parseInt(n, 10) || 0);
    const partsB = vB.split('.').map((n) => parseInt(n, 10) || 0);
    for (let i = 0; i < Math.max(partsA.length, partsB.length); i++) {
      const a = partsA[i] || 0;
      const b = partsB[i] || 0;
      if (a > b) return true;
      if (a < b) return false;
    }
    return false;
  };

  const fetchRemoteData = async (manual = false) => {
    try {
      const broadcastRes = await fetch(`/broadcast.json?t=${Date.now()}`);
      if (broadcastRes.ok) {
        const data: BroadcastPayload = await broadcastRes.json();
        const lastSeenBroadcastId = localStorage.getItem('xb_last_broadcast_seen');

        if (data && data.id && (data.id !== lastSeenBroadcastId || manual)) {
          setActiveBroadcast(data);
          setShowBroadcastModal(true);
          playChime('broadcast');
          sendSystemNotification(data.title, data.message);
          addLog(`Diffusion reçue : "${data.title}"`);
          if (data.id !== lastSeenBroadcastId) {
            pushNotification({
              title: data.title,
              message: data.message,
              type: 'broadcast',
            });
          }
        }
      }
    } catch {
      // Offline fallback
    }

    try {
      const updateRes = await fetch(`/app-update.json?t=${Date.now()}`);
      if (updateRes.ok) {
        const updateData: UpdateManifest = await updateRes.json();
        if (updateData && updateData.currentVersion) {
          if (isVersionGreater(updateData.currentVersion, APP_VERSION)) {
            setAvailableUpdate(updateData);
            const ignored = sessionStorage.getItem(`ignored_update_${updateData.currentVersion}`);
            if (!ignored || manual) {
              setShowUpdateModal(true);
            }
          } else if (manual) {
            showToast(`Vous utilisez déjà la dernière version XB TUNNEL (v${APP_VERSION}).`);
          }
        }
      }
    } catch {
      // Offline fallback
    }
  };

  useEffect(() => {
    fetchRemoteData(false);
    const pollInterval = setInterval(() => fetchRemoteData(false), 35000);
    return () => clearInterval(pollInterval);
  }, []);

  // 3B. Real-Time VPS Panel Sync + 4-Day Server Replacement Auto-Switch
  useEffect(() => {
    if (!installationId) return;
    const clientPath = `vpn_clients/${installationId}`;
    const unsub = onSnapshot(
      doc(db, 'vpn_clients', installationId),
      (snap) => {
        if (!snap.exists()) {
          setPanelSyncStatus('waiting');
          setConfig(null);
          localStorage.removeItem('xb_saved_ssh_config');
          if (isConnectedRef.current || isConnectingRef.current) {
            setIsConnected(false);
            setIsConnecting(false);
            setStatusText('Déconnecté');
          }
          return;
        }

        const data = snap.data();
        const remoteStatus = data.status === 'suspended' ? 'suspended' : 'active';
        const remoteName = String(data.clientName || '').trim();
        const remoteRemark = String(data.remark || DEFAULT_SSH_REMARK).trim();
        const remoteHost = String(data.sshHost || DEFAULT_SSH_HOST).trim();
        const remotePort = Number(data.sshPort || DEFAULT_SSH_PORT);
        const remoteUdpgw = Number(data.udpgwPort ?? DEFAULT_UDPGW_PORT);
        const remoteUser = String(data.sshUser || DEFAULT_SSH_USER).trim();
        const remotePass = String(data.sshPass || DEFAULT_SSH_PASS).trim();
        const remotePayload = String(data.payload || DEFAULT_SSH_PAYLOAD).trim();
        const remoteLimit = Number(data.maxConnections || DEFAULT_SSH_LIMIT);
        const remoteQuotaGb = Number(data.quotaGb || 0);
        const remoteQuotaBytes = Number(data.quotaBytes || 0);
        const remoteExpire = String(data.expireDate || '').trim();
        const remoteUsageKey = String(data.usageKey || '');
        const remoteRev = Number(data.configRevision || 1);
        const remoteServerRev = Number(data.serverRevision || 1);
        const remoteServerNotice = String(data.serverNotice || '').trim();

        if (remoteStatus === 'suspended') {
          setPanelSyncStatus('suspended');
          setIsConnected(false);
          setIsConnecting(false);
          setStatusText('Déconnecté');
          addLog('Accès VPN suspendu en temps réel depuis le Panel Admin');
          showToast('Accès suspendu par l’administrateur VPS.');
          return;
        }

        setPanelSyncStatus('active');
        setServerRevision(remoteServerRev);

        if (remoteName) {
          setUserName(remoteName);
          localStorage.setItem('xb_user_name', remoteName);
        }

        setTotalQuotaGb(remoteQuotaGb);
        localStorage.setItem('xb_total_quota_gb', String(remoteQuotaGb));

        if (remoteExpire) {
          const isoDate = remoteExpire.split('T')[0];
          setExpiryDate(isoDate);
          localStorage.setItem('xb_expiry_date', isoDate);
        }

        const prevUsageKey = localStorage.getItem('xb_panel_usage_key');
        if (remoteUsageKey && prevUsageKey !== remoteUsageKey) {
          localStorage.setItem('xb_panel_usage_key', remoteUsageKey);
          setTotalTrafficBytes(0);
          setLastMilestone200Mb(0);
          localStorage.setItem('xb_traffic_bytes', '0');
          localStorage.setItem('xb_last_milestone_200mb', '0');
        }

        const isUnlimited = remoteQuotaGb <= 0 || remoteQuotaBytes <= 0;
        // Toujours verrouillé (locked: true) — aucune modification manuelle côté client
        const syncedConfig: SshPayloadConfig = {
          raw: buildSshUri({
            remark: remoteRemark,
            sshHost: remoteHost,
            sshPort: remotePort,
            udpgwPort: remoteUdpgw,
            sshUser: remoteUser,
            sshPass: remotePass,
            payload: remotePayload,
          }),
          mode: 'SSH - Payload',
          remark: remoteRemark,
          sshHost: remoteHost,
          sshPort: remotePort,
          udpgwPort: remoteUdpgw,
          sshUser: remoteUser,
          sshPass: remotePass,
          payload: remotePayload,
          limit: remoteLimit,
          isUnlimited,
          isLocked: true,
          expireDate: remoteExpire || null,
          quotaBytes: isUnlimited ? null : remoteQuotaBytes,
        };

        setConfig(syncedConfig);
        localStorage.setItem('xb_saved_ssh_config', JSON.stringify(syncedConfig));

        const prevServerRev = parseInt(localStorage.getItem('xb_server_rev') || '0', 10);
        const lastRev = parseInt(localStorage.getItem('xb_panel_rev') || '0', 10);
        const serverChanged = prevServerRev > 0 && remoteServerRev > prevServerRev;

        localStorage.setItem('xb_server_rev', String(remoteServerRev));
        localStorage.setItem('xb_panel_rev', String(remoteRev));

        if (serverChanged) {
          const notifText =
            remoteServerNotice ||
            `Nouveau serveur SSH activé (Serveur #${remoteServerRev}). Basculement automatique effectué.`;
          setServerUpdateNotice(notifText);
          playChime('broadcast');
          sendSystemNotification('XB TUNNEL • Nouveau Serveur Activé', notifText);
          pushNotification({
            title: `Nouveau serveur #${remoteServerRev} (${remoteRemark})`,
            message: notifText,
            type: 'system',
          });
          addLog(`🔄 Nouveau serveur reçu (Rev #${remoteServerRev}) : ${notifText}`);
          showToast(notifText);

          // Reconnexion automatique sur le nouveau serveur si le tunnel était actif
          if (isConnectedRef.current || isConnectingRef.current) {
            setIsConnected(false);
            setIsConnecting(true);
            setStatusText('Connexion...');
            addLog('Basculement automatique du tunnel vers le nouveau serveur...');
            setTimeout(() => {
              setIsConnecting(false);
              setIsConnected(true);
              setStatusText('Protégé');
              playChime('success');
              addLog(`Tunnel reconnecté sur Serveur #${remoteServerRev} (${remoteRemark}) ✓`);
              showToast(`Connecté automatiquement au nouveau serveur #${remoteServerRev} !`);
            }, 850);
          }
        } else if (remoteRev !== lastRev) {
          playChime('success');
          const quotaText = isUnlimited ? 'Datos: Ilimitado' : `${remoteQuotaGb} Go`;
          addLog(`Compte activé depuis le Panel Admin : ${remoteRemark} (${quotaText} • Serveur #${remoteServerRev})`);
          pushNotification({
            title: 'Compte VPN Activé',
            message: `Bonjour ${remoteName || 'Client'}, votre accès verrouillé ${remoteRemark} (${quotaText}) est prêt. Appuyez sur START.`,
            type: 'system',
          });
          sendSystemNotification(
            'XB TUNNEL • Compte Activé',
            `Votre accès ${remoteRemark} (${quotaText}) est prêt. Touchez START pour vous connecter.`
          );
          showToast(`Compte activé (${remoteRemark} • ${quotaText}). Appuyez sur START.`);
        }
      },
      (err) => {
        handleFirestoreError(err, OperationType.GET, clientPath);
      }
    );

    return () => unsub();
  }, [installationId]);

  // 4. VPN Connection, Session Timer & Consumption Engine
  const isUnlimitedQuota = totalQuotaGb <= 0 || (config?.isUnlimited ?? true);

  const check200MoMilestone = (currentBytes: number) => {
    if (isUnlimitedQuota) return;
    const currentMb = currentBytes / (1024 * 1024);
    const milestoneCount = Math.floor(currentMb / 200);

    if (milestoneCount > lastMilestone200Mb) {
      setLastMilestone200Mb(milestoneCount);
      localStorage.setItem('xb_last_milestone_200mb', milestoneCount.toString());

      const consumedMbFormatted = Math.round(currentMb);
      const totalMb = totalQuotaGb * 1024;
      const remainingMbRaw = Math.max(0, totalMb - currentMb);
      const remainingGbFormatted = (remainingMbRaw / 1024).toFixed(2);
      const remainingMbFormatted = Math.round(remainingMbRaw).toString();

      const title = 'Alerte Consommation XB TUNNEL — 200 Mo';
      const body = `Cher ${userName || 'Client'}, vous venez de consommer 200 Mo ! Il vous reste ${remainingGbFormatted} Go.`;

      sendSystemNotification(title, body);
      playChime('alert');

      setConsumptionAlertData({
        consumedMb: consumedMbFormatted,
        remainingGb: remainingGbFormatted,
        remainingMb: remainingMbFormatted,
      });

      pushNotification({
        title: 'Alerte Consommation 200 Mo',
        message: body,
        type: 'consumption',
      });

      addLog(`Alerte 200 Mo déclenchée : ${remainingGbFormatted} Go restant`);
    }
  };

  useEffect(() => {
    let interval: ReturnType<typeof setInterval>;
    if (isConnected) {
      interval = setInterval(() => {
        const up = Math.floor(Math.random() * 850 + 150) / 10;
        const down = Math.floor(Math.random() * 3400 + 550) / 10;
        setUploadSpeed(up);
        setDownloadSpeed(down);
        setUploadSeries((prev) => [...prev.slice(1), up]);
        setDownloadSeries((prev) => [...prev.slice(1), down]);
        setSessionSeconds((s) => s + 1);

        const addedBytes = (up + down) * 1024;
        setTotalTrafficBytes((prev) => {
          const next = prev + addedBytes;
          localStorage.setItem('xb_traffic_bytes', next.toString());
          check200MoMilestone(next);
          return next;
        });

        if (hotspotEnabled) {
          setHotspotRelayedBytes((prev) => {
            const next = prev + Math.round(addedBytes * 0.35);
            localStorage.setItem('xb_hotspot_bytes', next.toString());
            return next;
          });
        }
      }, 1000);
    } else {
      setUploadSpeed(0);
      setDownloadSpeed(0);
      setSessionSeconds(0);
    }
    return () => clearInterval(interval);
  }, [isConnected, lastMilestone200Mb, userName, totalQuotaGb, hotspotEnabled, isUnlimitedQuota]);

  const formatDuration = (sec: number) => {
    const h = Math.floor(sec / 3600);
    const m = Math.floor((sec % 3600) / 60);
    const s = sec % 60;
    const mm = String(m).padStart(2, '0');
    const ss = String(s).padStart(2, '0');
    return h > 0 ? `${String(h).padStart(2, '0')}:${mm}:${ss}` : `${mm}:${ss}`;
  };

  const runPingTest = () => {
    setIsPinging(true);
    setTimeout(() => {
      const ms = Math.floor(Math.random() * 22 + 18);
      setPingLatency(ms);
      setIsPinging(false);
      addLog(`Latence tunnel vérifiée : ${ms} ms`);
    }, 480);
  };

  const daysUntilExpiry = useMemo(() => {
    if (!expiryDate) return DEFAULT_SSH_DAYS;
    const expiry = new Date(expiryDate);
    if (isNaN(expiry.getTime())) return DEFAULT_SSH_DAYS;
    const now = new Date();
    return Math.ceil((expiry.getTime() - now.getTime()) / (1000 * 60 * 60 * 24));
  }, [expiryDate]);

  const isExpired = Boolean(expiryDate) && daysUntilExpiry <= 0;

  const toggleConnection = () => {
    if (isConnected || isConnecting) {
      setIsConnected(false);
      setIsConnecting(false);
      setStatusText('Déconnecté');
      setPingLatency(null);
      addLog('Tunnel XB TUNNEL arrêté par l’utilisateur');
      showToast('Tunnel déconnecté.');
      return;
    }

    if (panelSyncStatus === 'suspended') {
      showToast('Votre accès SSH est suspendu par l’administrateur.');
      addLog('Connexion refusée : accès suspendu par le Panel Admin');
      return;
    }

    if (!config || panelSyncStatus === 'waiting') {
      showToast(`Compte en attente d’activation. Envoyez votre ID (${installationId}) à l’administrateur.`);
      addLog(`Connexion en attente : ID ${installationId} non activé dans le Panel Admin`);
      return;
    }

    if (isExpired) {
      showToast('Votre accès VPN a expiré. Contactez l’administrateur pour prolonger.');
      addLog('Connexion refusée : compte expiré');
      return;
    }

    setIsConnecting(true);
    setStatusText('Connexion...');
    addLog(`Connexion sécurisée -> Serveur Privé Verrouillé (#${serverRevision})...`);
    addLog(`Injection Payload chiffré (UDPGW:${config.udpgwPort})...`);

    setTimeout(() => {
      setIsConnecting(false);
      setIsConnected(true);
      setStatusText('Protégé');
      playChime('success');
      addLog(
        `Tunnel SSH - Payload établi • ${config.remark} • Datos: ${
          isUnlimitedQuota ? 'Ilimitado' : `${totalQuotaGb} Go`
        }`
      );
      showToast(`XB TUNNEL connecté (${config.remark}).`);
      runPingTest();
    }, 850);
  };

  const copyAppId = () => {
    navigator.clipboard.writeText(installationId);
    setCopiedId(true);
    setTimeout(() => setCopiedId(false), 2000);
    showToast(`ID App copié : ${installationId}`);
  };

  const handleTestBroadcastPush = () => {
    const simulatedBroadcast: BroadcastPayload = {
      id: `sim-${Date.now()}`,
      timestamp: new Date().toISOString(),
      title: adminSimTitle,
      message: adminSimMessage,
      priority: 'high',
    };
    setActiveBroadcast(simulatedBroadcast);
    setShowBroadcastModal(true);
    playChime('broadcast');
    sendSystemNotification(simulatedBroadcast.title, simulatedBroadcast.message);
    pushNotification({
      title: simulatedBroadcast.title,
      message: simulatedBroadcast.message,
      type: 'broadcast',
    });
    addLog(`Diffusion testée : ${simulatedBroadcast.title}`);
  };

  const toggleHotspotSharing = () => {
    const next = !hotspotEnabled;
    setHotspotEnabled(next);
    localStorage.setItem('xb_hotspot_enabled', String(next));
    if (next) {
      playChime('success');
      addLog(`Partage Hotspot activé sur ${hotspotIp}:${hotspotPort} (${hotspotProtocol})`);
      showToast(
        isConnected
          ? `Partage VPN via Hotspot activé (${hotspotIp}:${hotspotPort}).`
          : `Relais Hotspot prêt (${hotspotIp}:${hotspotPort}). Appuyez sur START.`
      );
    } else {
      addLog('Partage Hotspot arrêté par l’utilisateur');
      showToast('Partage VPN via Hotspot désactivé.');
    }
  };

  const copyHotspotValue = (label: string, value: string) => {
    navigator.clipboard.writeText(value).catch(() => {});
    setCopiedHotspotField(label);
    setTimeout(() => setCopiedHotspotField((curr) => (curr === label ? null : curr)), 2000);
    showToast(`${label} copié : ${value}`);
  };

  // Calculations
  const currentMb = totalTrafficBytes / (1024 * 1024);
  const totalMb = Math.max(1, totalQuotaGb * 1024);
  const remainingMb = isUnlimitedQuota ? 0 : Math.max(0, totalMb - currentMb);
  const remainingGb = (remainingMb / 1024).toFixed(2);
  const usagePercentage = isUnlimitedQuota ? 100 : Math.min(100, Math.round((currentMb / totalMb) * 100));

  const unreadCount = notifications.filter((n) => !n.isRead).length;

  const filteredLogs = useMemo(() => {
    if (logFilter === 'all') return logs;
    if (logFilter === 'alerts') {
      return logs.filter(
        (l) =>
          l.includes('Alerte') ||
          l.includes('refusée') ||
          l.includes('suspendu') ||
          l.includes('Diffusion') ||
          l.includes('Nouveau serveur')
      );
    }
    return logs.filter(
      (l) =>
        l.includes('Tunnel') ||
        l.includes('Injection') ||
        l.includes('SSH') ||
        l.includes('Serveur') ||
        l.includes('Latence')
    );
  }, [logs, logFilter]);

  const isClientReady = Boolean(config) && panelSyncStatus === 'active' && !isExpired;

  return (
    <div className="min-h-screen bg-[#FDF7FA] dark:bg-[#0A070D] text-slate-900 dark:text-slate-100 flex flex-col transition-colors duration-200 selection:bg-pink-500 selection:text-white pb-20 lg:pb-8">
      {/* Subtle Top Toast Banner */}
      {snackMessage && (
        <div
          role="status"
          className="fixed bottom-36 lg:bottom-20 right-4 left-4 sm:left-auto sm:right-6 z-[90] flex items-center gap-3 px-4 py-3 rounded-xl bg-[#1A1221] text-white border border-pink-500/40 shadow-xl shadow-pink-500/15 max-w-md ml-auto"
        >
          <XbShield size={20} isConnected={isConnected} />
          <span className="text-xs font-medium leading-snug">{snackMessage}</span>
        </div>
      )}

      {/* ================================================================ */}
      {/* TOP BAR                                                          */}
      {/* ================================================================ */}
      <header className="sticky top-0 z-30 border-b border-pink-200/70 dark:border-pink-900/35 bg-white/90 dark:bg-[#0A070D]/90 backdrop-blur-md">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 h-16 flex items-center justify-between gap-6">
          {/* Brand Wordmark */}
          <button
            onClick={() => setActiveTab('dashboard')}
            className="flex items-center gap-3 whitespace-nowrap shrink-0 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-pink-500 rounded-lg pr-2"
          >
            <XbShield size={32} isGlowing={!isConnected} isConnected={isConnected} />
            <div className="text-left">
              <span className="text-lg font-extrabold tracking-tight text-slate-900 dark:text-white block leading-none">
                XB TUNNEL
              </span>
              <span className="text-[10px] font-bold tracking-widest uppercase text-pink-600 dark:text-pink-400">
                PRO • VPN AUTO-CONFIG
              </span>
            </div>
          </button>

          {/* Primary Navigation (Desktop) */}
          <nav className="hidden lg:flex items-center gap-5 text-sm font-medium" aria-label="Navigation principale">
            {[
              { id: 'dashboard', label: 'Client VPN' },
              { id: 'panel', label: 'Panel Admin VPS' },
              { id: 'logs', label: 'Journaux' },
              { id: 'broadcast', label: 'Diffusion' },
            ].map((item) => {
              const active = activeTab === item.id;
              return (
                <button
                  key={item.id}
                  onClick={() => setActiveTab(item.id as NavTab)}
                  className={`relative py-1 whitespace-nowrap shrink-0 transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-pink-500 rounded ${
                    active
                      ? 'text-pink-600 dark:text-pink-400 font-semibold'
                      : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white'
                  }`}
                >
                  {item.label}
                  {active && (
                    <span className="absolute left-0 right-0 -bottom-[21px] h-[2px] bg-gradient-to-r from-pink-500 to-rose-500 rounded-full" />
                  )}
                </button>
              );
            })}
          </nav>

          {/* Action Cluster */}
          <div className="flex items-center gap-1.5 shrink-0">
            <button
              onClick={() => setShowNotificationDrawer(true)}
              aria-label="Ouvrir le centre de notifications"
              className="relative p-2.5 rounded-lg text-slate-600 dark:text-slate-300 hover:bg-pink-50 dark:hover:bg-[#1E1626] transition-colors"
            >
              <Bell size={19} />
              {unreadCount > 0 && (
                <span className="absolute top-1.5 right-1.5 w-2 h-2 rounded-full bg-pink-500 ring-2 ring-white dark:ring-[#0A070D]" />
              )}
            </button>

            <button
              onClick={() => setIsDark(!isDark)}
              aria-label={isDark ? 'Passer en mode clair' : 'Passer en mode sombre'}
              className="p-2.5 rounded-lg text-slate-600 dark:text-slate-300 hover:bg-pink-50 dark:hover:bg-[#1E1626] transition-colors"
            >
              {isDark ? <Sun size={19} /> : <Moon size={19} />}
            </button>

            <button
              onClick={() => setShowSettings(true)}
              aria-label="Ouvrir les paramètres"
              className="p-2.5 rounded-lg text-slate-600 dark:text-slate-300 hover:bg-pink-50 dark:hover:bg-[#1E1626] transition-colors"
            >
              <Settings size={19} />
            </button>
          </div>
        </div>
      </header>

      {/* ================================================================ */}
      {/* MAIN CONTENT                                                     */}
      {/* ================================================================ */}
      <main className="flex-1 max-w-6xl w-full mx-auto px-4 sm:px-6 pt-6 pb-8">
        {/* ==================== TAB: VPS ADMIN PANEL ==================== */}
        {activeTab === 'panel' && (
          <VpsAdminPanel
            user={firebaseUser}
            authReady={authReady}
            simulatorAppId={installationId}
            onShowToast={showToast}
            onJumpToClientSimulator={() => setActiveTab('dashboard')}
          />
        )}

        {/* ==================== TAB: CLIENT DASHBOARD (START-ONLY) ==================== */}
        {activeTab === 'dashboard' && (
          <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
            {/* LEFT COLUMN (7 cols): Pure START Cockpit + Real-Time Server Switch Notice */}
            <div className="lg:col-span-7 space-y-6">
              {serverUpdateNotice && (
                <div className="rounded-2xl bg-emerald-500/10 border border-emerald-500/35 px-4 py-3.5 flex items-start justify-between gap-3">
                  <div className="flex items-start gap-2.5">
                    <Radio size={17} className="text-emerald-500 shrink-0 mt-0.5" />
                    <div>
                      <div className="text-xs font-extrabold text-emerald-600 dark:text-emerald-400">
                        Serveur #{serverRevision} activé en temps réel
                      </div>
                      <p className="text-xs text-slate-700 dark:text-slate-200 mt-0.5">
                        {serverUpdateNotice}
                      </p>
                    </div>
                  </div>
                  <button
                    onClick={() => setServerUpdateNotice(null)}
                    className="text-slate-400 hover:text-slate-700 dark:hover:text-white"
                    aria-label="Fermer la notification serveur"
                  >
                    <X size={15} />
                  </button>
                </div>
              )}

              {/* HERO COCKPIT CARD */}
              <section className="rounded-2xl bg-white dark:bg-[#15101A] border border-pink-200/70 dark:border-pink-900/35 p-6 sm:p-8 shadow-sm shadow-pink-500/5">
                {/* Status Bar */}
                <div className="flex flex-wrap items-center justify-between gap-2 pb-5 border-b border-pink-100 dark:border-pink-950/60">
                  <div className="flex items-center gap-2.5">
                    <span
                      className={`w-2.5 h-2.5 rounded-full ${
                        isConnected
                          ? 'bg-emerald-500 shadow-[0_0_8px_rgba(16,185,129,0.7)]'
                          : isConnecting
                          ? 'bg-pink-500 animate-pulse'
                          : 'bg-slate-400 dark:bg-slate-600'
                      }`}
                    />
                    <span className="text-sm font-semibold text-slate-900 dark:text-white">
                      {statusText}
                    </span>
                    <span className="text-slate-300 dark:text-slate-700">•</span>
                    {panelSyncStatus === 'active' && !isExpired && (
                      <span className="text-[11px] font-semibold text-emerald-600 dark:text-emerald-400 flex items-center gap-1">
                        <Lock size={12} /> Compte activé & verrouillé
                      </span>
                    )}
                    {panelSyncStatus === 'waiting' && (
                      <span className="text-[11px] font-semibold text-amber-500 flex items-center gap-1">
                        <AlertTriangle size={12} /> En attente d’activation
                      </span>
                    )}
                    {panelSyncStatus === 'suspended' && (
                      <span className="text-[11px] font-semibold text-rose-500 flex items-center gap-1">
                        <AlertTriangle size={12} /> Suspendu
                      </span>
                    )}
                    {panelSyncStatus === 'active' && isExpired && (
                      <span className="text-[11px] font-semibold text-rose-500 flex items-center gap-1">
                        <AlertTriangle size={12} /> Expiré
                      </span>
                    )}
                  </div>

                  <div className="flex items-center gap-3 text-xs text-slate-500 dark:text-slate-400 tabular-nums">
                    {isConnected && (
                      <span className="font-mono font-medium text-slate-700 dark:text-slate-200">
                        {formatDuration(sessionSeconds)}
                      </span>
                    )}
                    <button
                      onClick={runPingTest}
                      disabled={isPinging}
                      className="flex items-center gap-1.5 text-xs font-medium text-slate-600 dark:text-slate-300 hover:text-pink-500 transition-colors"
                      title="Tester la latence"
                    >
                      <Activity size={14} className={isPinging ? 'animate-spin text-pink-500' : ''} />
                      <span className="font-mono">
                        {isPinging ? '...' : pingLatency ? `${pingLatency} ms` : 'Test Ping'}
                      </span>
                    </button>
                  </div>
                </div>

                {/* Main START Ring + Locked Profile Summary */}
                <div className="py-8 flex flex-col sm:flex-row items-center gap-7">
                  <div className="relative flex items-center justify-center shrink-0">
                    {isConnecting && (
                      <span className="absolute -inset-3 rounded-full border-2 border-pink-500/40 border-t-pink-500 animate-spin" />
                    )}
                    {isConnected && (
                      <span className="absolute -inset-2.5 rounded-full bg-emerald-500/15 animate-pulse" />
                    )}
                    <button
                      onClick={toggleConnection}
                      aria-label={isConnected ? 'Arrêter le tunnel VPN' : 'Démarrer le tunnel VPN'}
                      className={`relative w-36 h-36 rounded-full flex flex-col items-center justify-center transition-all duration-200 focus-visible:outline-none focus-visible:ring-4 focus-visible:ring-pink-500/40 ${
                        isConnected
                          ? 'bg-emerald-500/15 border-2 border-emerald-500 text-emerald-500 shadow-[0_0_32px_rgba(16,185,129,0.3)] hover:bg-emerald-500/20'
                          : isConnecting
                          ? 'bg-pink-500/15 border-2 border-pink-500 text-pink-500'
                          : isClientReady
                          ? 'bg-gradient-to-br from-pink-500 to-rose-600 text-white shadow-[0_0_30px_rgba(236,72,153,0.38)] hover:brightness-110'
                          : 'bg-pink-500/10 border-2 border-pink-500/35 text-pink-500 hover:border-pink-500'
                      }`}
                    >
                      <Power size={40} strokeWidth={2.4} />
                      <span className="text-sm font-extrabold tracking-widest uppercase mt-2">
                        {isConnected ? 'ARRÊTER' : isConnecting ? 'CONNEXION' : 'START'}
                      </span>
                    </button>
                  </div>

                  <div className="flex-1 w-full text-center sm:text-left space-y-3">
                    <div>
                      <div className="text-xs font-medium text-slate-500 dark:text-slate-400">
                        {isClientReady
                          ? `Compte activé • Serveur #${serverRevision}`
                          : 'Aucune configuration manuelle requise'}
                      </div>
                      <h1 className="text-xl font-extrabold text-slate-900 dark:text-white tracking-tight mt-0.5 truncate">
                        {config ? config.remark : 'En attente d’activation'}
                      </h1>
                    </div>

                    <div className="grid grid-cols-2 gap-3 pt-1">
                      <div className="rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35 px-3.5 py-2.5">
                        <div className="text-[11px] text-slate-500 dark:text-slate-400">Serveur VPN</div>
                        <div className="text-xs font-semibold font-mono text-slate-900 dark:text-slate-100 truncate mt-0.5 flex items-center justify-center sm:justify-start gap-1.5">
                          <Lock size={12} className="text-pink-500 shrink-0" />
                          <span>{config ? `Verrouillé #${serverRevision}` : 'Non assigné'}</span>
                        </div>
                      </div>
                      <div className="rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35 px-3.5 py-2.5">
                        <div className="text-[11px] text-slate-500 dark:text-slate-400">Statut accès</div>
                        <div className="text-xs font-semibold font-mono text-slate-900 dark:text-slate-100 truncate mt-0.5">
                          {panelSyncStatus === 'suspended'
                            ? 'Suspendu'
                            : isExpired
                            ? 'Expiré'
                            : panelSyncStatus === 'active'
                            ? 'Prêt • START'
                            : 'En attente'}
                        </div>
                      </div>
                    </div>

                    {config && (
                      <div className="flex flex-wrap items-center justify-center sm:justify-start gap-x-4 gap-y-1 text-[11px] font-mono text-slate-500 dark:text-slate-400">
                        <span>
                          Datos:{' '}
                          <strong className="text-pink-500">
                            {isUnlimitedQuota ? 'Ilimitado' : `${totalQuotaGb} Go`}
                          </strong>
                        </span>
                        {expiryDate && (
                          <span>
                            Expire: <strong className="text-slate-700 dark:text-slate-200">{expiryDate}</strong>
                          </span>
                        )}
                      </div>
                    )}
                  </div>
                </div>

                {/* Live Speed & SVG Bandwidth Graph */}
                <div className="space-y-3 pt-2">
                  <div className="grid grid-cols-2 gap-3">
                    <div className="flex items-center justify-between px-3.5 py-2.5 rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35">
                      <div className="flex items-center gap-2">
                        <ArrowDown size={15} className="text-pink-500" />
                        <span className="text-xs text-slate-500 dark:text-slate-400">Download</span>
                      </div>
                      <span className="text-sm font-bold font-mono tabular-nums text-slate-900 dark:text-white">
                        {downloadSpeed.toFixed(1)} <span className="text-xs font-normal text-slate-400">KB/s</span>
                      </span>
                    </div>

                    <div className="flex items-center justify-between px-3.5 py-2.5 rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35">
                      <div className="flex items-center gap-2">
                        <ArrowUp size={15} className="text-emerald-500" />
                        <span className="text-xs text-slate-500 dark:text-slate-400">Upload</span>
                      </div>
                      <span className="text-sm font-bold font-mono tabular-nums text-slate-900 dark:text-white">
                        {uploadSpeed.toFixed(1)} <span className="text-xs font-normal text-slate-400">KB/s</span>
                      </span>
                    </div>
                  </div>

                  <TrafficChart
                    uploadSeries={uploadSeries}
                    downloadSeries={downloadSeries}
                    isConnected={isConnected}
                  />
                </div>
              </section>
            </div>

            {/* RIGHT COLUMN (5 cols) */}
            <div className="lg:col-span-5 space-y-6">
              {/* DEVICE ID CARD */}
              <section className="rounded-2xl bg-white dark:bg-[#15101A] border border-pink-200/70 dark:border-pink-900/35 p-5 sm:p-6 shadow-sm space-y-3">
                <div className="flex items-center justify-between">
                  <span className="text-xs font-bold text-slate-900 dark:text-white">
                    Votre ID Appareil XB TUNNEL
                  </span>
                  <span className="text-[11px] font-mono text-pink-500 font-bold">v{APP_VERSION}</span>
                </div>

                <div className="flex items-center justify-between gap-3 px-4 py-3 rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35">
                  <code className="font-mono text-base font-extrabold tracking-wider text-pink-600 dark:text-pink-400">
                    {installationId}
                  </code>
                  <button
                    onClick={copyAppId}
                    className="min-h-[36px] px-3 rounded-lg bg-white dark:bg-[#1E1626] border border-pink-200 dark:border-pink-900/40 text-xs font-semibold text-slate-700 dark:text-slate-200 hover:border-pink-500 transition-colors flex items-center gap-1.5"
                  >
                    {copiedId ? <Check size={14} className="text-emerald-500" /> : <Copy size={14} />}
                    <span>{copiedId ? 'Copié' : 'Copier'}</span>
                  </button>
                </div>

                <p className="text-xs text-slate-500 dark:text-slate-400 leading-relaxed">
                  Envoyez uniquement cet ID à l’administrateur. Dès qu’il active votre compte dans le Panel, votre configuration verrouillée est envoyée automatiquement ici — il suffit d’appuyer sur <strong>START</strong>.
                </p>
              </section>

              {/* SUBSCRIPTION & DATA CARD */}
              <section className="rounded-2xl bg-white dark:bg-[#15101A] border border-pink-200/70 dark:border-pink-900/35 p-5 sm:p-6 shadow-sm space-y-4">
                <div className="flex items-center justify-between">
                  <div className="flex items-center gap-2">
                    <Database size={17} className="text-pink-500" />
                    <h2 className="text-sm font-bold text-slate-900 dark:text-white">
                      Mon Compte & Consommation
                    </h2>
                  </div>
                  <span className="text-xs font-semibold text-slate-500 dark:text-slate-400 flex items-center gap-1.5">
                    <User size={13} className="text-pink-500" />
                    {userName}
                  </span>
                </div>

                {isUnlimitedQuota ? (
                  <div className="rounded-xl bg-gradient-to-br from-pink-500/15 to-rose-600/10 border border-pink-500/30 p-4 flex items-center justify-between">
                    <div>
                      <div className="text-xs font-semibold text-pink-600 dark:text-pink-400">
                        Datos : Ilimitado
                      </div>
                      <div className="text-2xl font-extrabold font-mono text-slate-900 dark:text-white mt-0.5 flex items-center gap-2">
                        <InfinityIcon size={24} className="text-pink-500" />
                        <span>Illimité</span>
                      </div>
                      <div className="text-[11px] text-slate-500 dark:text-slate-400 mt-1">
                        Trafic session cumulé : {formatBytesUtil(totalTrafficBytes)}
                      </div>
                    </div>
                    <div className="text-right">
                      <span className="text-[11px] font-bold px-2.5 py-1 rounded-lg bg-pink-500 text-white">
                        Serveur #{serverRevision}
                      </span>
                    </div>
                  </div>
                ) : (
                  <div className="space-y-2">
                    <div className="flex items-baseline justify-between">
                      <span className="text-2xl font-extrabold font-mono tabular-nums text-slate-900 dark:text-white">
                        {remainingGb} <span className="text-sm font-semibold text-pink-500">Go restants</span>
                      </span>
                      <span className="text-xs font-mono text-slate-500 dark:text-slate-400 tabular-nums">
                        {formatBytesUtil(totalTrafficBytes)} / {totalQuotaGb} Go
                      </span>
                    </div>

                    <div className="w-full h-2.5 rounded-full bg-slate-100 dark:bg-[#0D0A11] overflow-hidden border border-slate-200/50 dark:border-pink-900/40">
                      <div
                        className={`h-full rounded-full transition-all duration-300 ${
                          usagePercentage >= 90 ? 'bg-rose-500' : 'bg-gradient-to-r from-pink-500 to-rose-500'
                        }`}
                        style={{ width: `${usagePercentage}%` }}
                      />
                    </div>
                  </div>
                )}

                <div className="flex items-center justify-between text-xs pt-1 border-t border-pink-100 dark:border-pink-950/60">
                  <span className="text-slate-500 dark:text-slate-400">Validité du compte</span>
                  <span
                    className={`font-semibold tabular-nums ${
                      !expiryDate
                        ? 'text-slate-400'
                        : daysUntilExpiry <= 2
                        ? 'text-rose-500'
                        : daysUntilExpiry <= 5
                        ? 'text-amber-500'
                        : 'text-slate-700 dark:text-slate-200'
                    }`}
                  >
                    {expiryDate
                      ? `${expiryDate} (${daysUntilExpiry > 0 ? `${daysUntilExpiry} j` : 'Expiré'})`
                      : 'En attente d’activation'}
                  </span>
                </div>
              </section>

              {/* HOTSPOT & PANEL */}
              <section className="rounded-2xl bg-white dark:bg-[#15101A] border border-pink-200/70 dark:border-pink-900/35 p-5 sm:p-6 shadow-sm space-y-3">
                <h2 className="text-sm font-bold text-slate-900 dark:text-white">
                  Outils & Administration
                </h2>

                <div className="space-y-2">
                  <button
                    onClick={() => setActiveTab('hotspot')}
                    className="w-full flex items-center justify-between p-3.5 rounded-xl bg-pink-50/60 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35 hover:border-pink-500/50 transition-colors text-left"
                  >
                    <div className="flex items-center gap-3">
                      <Wifi size={18} className={hotspotEnabled ? 'text-emerald-500' : 'text-pink-500'} />
                      <div>
                        <div className="text-xs font-bold text-slate-900 dark:text-white">
                          Partage Hotspot VPN
                        </div>
                        <div className="text-[11px] text-slate-500 dark:text-slate-400 font-mono">
                          {hotspotEnabled
                            ? `Actif • ${hotspotIp}:${hotspotPort}`
                            : 'Partager le tunnel VPN sans root'}
                        </div>
                      </div>
                    </div>
                    <ChevronRight size={16} className="text-slate-400" />
                  </button>

                  <button
                    onClick={() => setActiveTab('panel')}
                    className="w-full flex items-center justify-between p-3.5 rounded-xl bg-pink-50/60 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35 hover:border-pink-500/50 transition-colors text-left"
                  >
                    <div className="flex items-center gap-3">
                      <Server size={18} className="text-pink-500" />
                      <div>
                        <div className="text-xs font-bold text-slate-900 dark:text-white">
                          Panel Admin VPS
                        </div>
                        <div className="text-[11px] text-slate-500 dark:text-slate-400">
                          Activer un ID & remplacer le serveur (cycle 4 jours)
                        </div>
                      </div>
                    </div>
                    <ChevronRight size={16} className="text-slate-400" />
                  </button>
                </div>
              </section>
            </div>
          </div>
        )}

        {/* ==================== TAB: HOTSPOT VPN SHARING ==================== */}
        {activeTab === 'hotspot' && (
          <div className="space-y-6">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <button
                onClick={() => setActiveTab('dashboard')}
                className="inline-flex items-center gap-2 px-3.5 py-2 rounded-xl bg-white dark:bg-[#15101A] border border-pink-200/70 dark:border-pink-900/35 text-xs font-semibold text-slate-700 dark:text-slate-200 hover:border-pink-500 transition-colors"
              >
                <ArrowLeft size={15} />
                <span>Retour au Client VPN</span>
              </button>

              <span className="text-xs font-mono text-pink-500 font-semibold">
                Relais Hotspot SSH • Sans Root
              </span>
            </div>

            <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
              <div className="lg:col-span-7 rounded-2xl bg-white dark:bg-[#15101A] border border-pink-200/70 dark:border-pink-900/35 p-6 shadow-sm space-y-6">
                <div className="flex flex-wrap items-center justify-between gap-4 pb-5 border-b border-pink-100 dark:border-pink-950/60">
                  <div className="flex items-center gap-3.5">
                    <div
                      className={`w-12 h-12 rounded-2xl flex items-center justify-center border ${
                        hotspotEnabled
                          ? 'bg-emerald-500/15 border-emerald-500/40 text-emerald-500'
                          : 'bg-pink-500/15 border-pink-500/30 text-pink-500'
                      }`}
                    >
                      <Share2 size={22} />
                    </div>
                    <div>
                      <h1 className="text-lg font-extrabold text-slate-900 dark:text-white">
                        Partage VPN via Hotspot
                      </h1>
                      <p className="text-xs text-slate-500 dark:text-slate-400">
                        {hotspotEnabled
                          ? `Proxy local actif sur ${hotspotIp}:${hotspotPort}`
                          : 'Activez le serveur proxy local pour partager le tunnel SSH'}
                      </p>
                    </div>
                  </div>

                  <button
                    onClick={toggleHotspotSharing}
                    className={`min-h-[42px] px-5 rounded-xl font-bold text-xs flex items-center gap-2 transition-colors ${
                      hotspotEnabled
                        ? 'bg-emerald-600 hover:bg-emerald-700 text-white'
                        : 'bg-gradient-to-r from-pink-500 to-rose-600 text-white'
                    }`}
                  >
                    <Power size={15} />
                    <span>{hotspotEnabled ? 'Désactiver le partage' : 'Activer le partage'}</span>
                  </button>
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div className="rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35 p-4 space-y-2">
                    <div className="flex items-center justify-between">
                      <span className="text-xs text-slate-500 dark:text-slate-400">Adresse IP du Proxy</span>
                      <button
                        onClick={() => copyHotspotValue('IP Proxy', hotspotIp)}
                        className="text-xs font-medium text-pink-500 flex items-center gap-1"
                      >
                        {copiedHotspotField === 'IP Proxy' ? <Check size={13} /> : <Copy size={13} />}
                        <span>Copier</span>
                      </button>
                    </div>
                    <input
                      type="text"
                      value={hotspotIp}
                      onChange={(e) => {
                        setHotspotIp(e.target.value);
                        localStorage.setItem('xb_hotspot_ip', e.target.value);
                      }}
                      className="w-full bg-transparent text-lg font-extrabold font-mono text-slate-900 dark:text-white focus:outline-none"
                    />
                  </div>

                  <div className="rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35 p-4 space-y-2">
                    <div className="flex items-center justify-between">
                      <span className="text-xs text-slate-500 dark:text-slate-400">Port du Proxy</span>
                      <button
                        onClick={() => copyHotspotValue('Port Proxy', hotspotPort)}
                        className="text-xs font-medium text-pink-500 flex items-center gap-1"
                      >
                        {copiedHotspotField === 'Port Proxy' ? <Check size={13} /> : <Copy size={13} />}
                        <span>Copier</span>
                      </button>
                    </div>
                    <input
                      type="text"
                      value={hotspotPort}
                      onChange={(e) => {
                        setHotspotPort(e.target.value);
                        localStorage.setItem('xb_hotspot_port', e.target.value);
                      }}
                      className="w-full bg-transparent text-lg font-extrabold font-mono text-pink-500 focus:outline-none"
                    />
                  </div>
                </div>

                <div className="space-y-2">
                  <span className="text-xs font-semibold text-slate-700 dark:text-slate-300 block">
                    Protocole du relais local
                  </span>
                  <div className="grid grid-cols-2 gap-2.5">
                    {(['HTTP', 'SOCKS5'] as const).map((proto) => (
                      <button
                        key={proto}
                        onClick={() => {
                          setHotspotProtocol(proto);
                          localStorage.setItem('xb_hotspot_proto', proto);
                          if (proto === 'SOCKS5' && hotspotPort === '8080') {
                            setHotspotPort('10808');
                            localStorage.setItem('xb_hotspot_port', '10808');
                          } else if (proto === 'HTTP' && hotspotPort === '10808') {
                            setHotspotPort('8080');
                            localStorage.setItem('xb_hotspot_port', '8080');
                          }
                        }}
                        className={`min-h-[42px] rounded-xl text-xs font-semibold border transition-colors ${
                          hotspotProtocol === proto
                            ? 'bg-pink-500/15 border-pink-500 text-pink-600 dark:text-pink-400'
                            : 'bg-pink-50/50 dark:bg-[#0D0A11] border-slate-200 dark:border-pink-900/40 text-slate-600 dark:text-slate-400'
                        }`}
                      >
                        Proxy {proto} ({proto === 'HTTP' ? 'Port 8080' : 'Port 10808'})
                      </button>
                    ))}
                  </div>
                </div>

                <div className="flex items-center justify-between pt-2 border-t border-pink-100 dark:border-pink-950/60 text-xs">
                  <span className="text-slate-500 dark:text-slate-400">Données relayées via Hotspot</span>
                  <span className="font-mono font-bold text-slate-900 dark:text-white tabular-nums">
                    {formatBytesUtil(hotspotRelayedBytes)}
                  </span>
                </div>
              </div>

              <div className="lg:col-span-5 rounded-2xl bg-white dark:bg-[#15101A] border border-pink-200/70 dark:border-pink-900/35 p-6 shadow-sm space-y-4">
                <div className="flex items-center gap-2.5">
                  <Smartphone size={18} className="text-pink-500" />
                  <h2 className="text-sm font-bold text-slate-900 dark:text-white">
                    Configuration de l’appareil secondaire
                  </h2>
                </div>

                <div className="space-y-3 text-xs text-slate-600 dark:text-slate-300 leading-relaxed">
                  <div className="p-3.5 rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35">
                    <span className="font-bold text-pink-500">1. Point d’accès Wi-Fi :</span> Activez le partage de connexion sur ce téléphone.
                  </div>
                  <div className="p-3.5 rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35">
                    <span className="font-bold text-pink-500">2. Options Wi-Fi du second appareil :</span> Proxy → <span className="font-semibold">Manuel</span>.
                  </div>
                  <div className="p-3.5 rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35">
                    <span className="font-bold text-pink-500">3. Hôte & Port :</span>{' '}
                    <code className="font-mono font-bold text-slate-900 dark:text-white">{hotspotIp}</code> :{' '}
                    <code className="font-mono font-bold text-pink-500">{hotspotPort}</code>.
                  </div>
                </div>
              </div>
            </div>
          </div>
        )}

        {/* ==================== TAB: LOGS ==================== */}
        {activeTab === 'logs' && (
          <div className="rounded-2xl bg-white dark:bg-[#15101A] border border-pink-200/70 dark:border-pink-900/35 p-6 shadow-sm space-y-4">
            <div className="flex flex-wrap items-center justify-between gap-3 pb-4 border-b border-pink-100 dark:border-pink-950/60">
              <div className="flex items-center gap-2.5">
                <Terminal size={18} className="text-pink-500" />
                <h2 className="text-base font-bold text-slate-900 dark:text-white">
                  Journaux Tunnel VPN
                </h2>
              </div>

              <div className="flex items-center gap-2">
                {(['all', 'tunnel', 'alerts'] as const).map((f) => (
                  <button
                    key={f}
                    onClick={() => setLogFilter(f)}
                    className={`px-3 py-1.5 rounded-lg text-xs font-semibold transition-colors ${
                      logFilter === f
                        ? 'bg-pink-500 text-white'
                        : 'bg-pink-50 dark:bg-[#0D0A11] text-slate-600 dark:text-slate-400'
                    }`}
                  >
                    {f === 'all' ? 'Tout' : f === 'tunnel' ? 'Tunnel' : 'Alertes'}
                  </button>
                ))}
                <button
                  onClick={() => setLogs([])}
                  className="p-2 rounded-lg text-slate-400 hover:text-rose-500 hover:bg-rose-500/10 transition-colors"
                  title="Vider les journaux"
                >
                  <Trash2 size={15} />
                </button>
              </div>
            </div>

            <div className="rounded-xl bg-[#0D0A11] border border-pink-900/40 p-4 font-mono text-xs text-slate-300 space-y-1.5 max-h-[460px] overflow-y-auto">
              {filteredLogs.length === 0 ? (
                <div className="text-slate-500 py-8 text-center">Aucun événement enregistré.</div>
              ) : (
                filteredLogs.map((log, i) => (
                  <div
                    key={i}
                    className={`leading-relaxed ${
                      log.includes('Alerte') || log.includes('refusée') || log.includes('suspendu')
                        ? 'text-rose-400'
                        : log.includes('établi') || log.includes('activé') || log.includes('reconnecté')
                        ? 'text-emerald-400'
                        : 'text-pink-200/90'
                    }`}
                  >
                    {log}
                  </div>
                ))
              )}
            </div>
          </div>
        )}

        {/* ==================== TAB: BROADCAST ==================== */}
        {activeTab === 'broadcast' && (
          <div className="max-w-2xl mx-auto rounded-2xl bg-white dark:bg-[#15101A] border border-pink-200/70 dark:border-pink-900/35 p-6 shadow-sm space-y-5">
            <div className="flex items-center gap-3 pb-4 border-b border-pink-100 dark:border-pink-950/60">
              <div className="p-2.5 rounded-xl bg-pink-500/15 text-pink-500">
                <Radio size={20} />
              </div>
              <div>
                <h2 className="text-base font-bold text-slate-900 dark:text-white">
                  Diffusion & Mises à jour XB TUNNEL
                </h2>
                <p className="text-xs text-slate-500 dark:text-slate-400">
                  Simulateur de notification push globale
                </p>
              </div>
            </div>

            <div className="space-y-3">
              <div>
                <label className="block text-xs font-semibold text-slate-700 dark:text-slate-300 mb-1.5">
                  Titre de l’annonce
                </label>
                <input
                  type="text"
                  value={adminSimTitle}
                  onChange={(e) => setAdminSimTitle(e.target.value)}
                  className="w-full min-h-[42px] px-3.5 py-2 rounded-xl bg-pink-50/50 dark:bg-[#0D0A11] border border-slate-200 dark:border-pink-900/40 text-sm text-slate-900 dark:text-white focus:border-pink-500 focus:outline-none"
                />
              </div>

              <div>
                <label className="block text-xs font-semibold text-slate-700 dark:text-slate-300 mb-1.5">
                  Message
                </label>
                <textarea
                  rows={3}
                  value={adminSimMessage}
                  onChange={(e) => setAdminSimMessage(e.target.value)}
                  className="w-full px-3.5 py-2.5 rounded-xl bg-pink-50/50 dark:bg-[#0D0A11] border border-slate-200 dark:border-pink-900/40 text-sm text-slate-900 dark:text-white focus:border-pink-500 focus:outline-none resize-none"
                />
              </div>

              <div className="flex flex-wrap gap-2.5 pt-1">
                <button
                  onClick={handleTestBroadcastPush}
                  className="min-h-[42px] px-5 rounded-xl bg-gradient-to-r from-pink-500 to-rose-600 text-white text-xs font-bold flex items-center gap-2"
                >
                  <Send size={15} />
                  <span>Tester l’envoi Push</span>
                </button>
                <button
                  onClick={() => fetchRemoteData(true)}
                  className="min-h-[42px] px-4 rounded-xl bg-slate-100 dark:bg-[#1E1626] text-slate-700 dark:text-slate-200 text-xs font-semibold flex items-center gap-2"
                >
                  <RefreshCw size={15} />
                  <span>Vérifier mises à jour</span>
                </button>
              </div>
            </div>
          </div>
        )}
      </main>

      {/* ================================================================ */}
      {/* MOBILE BOTTOM NAVIGATION                                         */}
      {/* ================================================================ */}
      <nav
        aria-label="Navigation mobile"
        className="lg:hidden fixed bottom-0 left-0 right-0 z-30 bg-white/95 dark:bg-[#0A070D]/95 backdrop-blur-md border-t border-pink-200/70 dark:border-pink-900/35 px-2 py-1.5 flex items-center justify-around"
      >
        {[
          { id: 'dashboard', label: 'Client VPN', icon: Shield },
          { id: 'panel', label: 'VPS Admin', icon: Server },
          { id: 'logs', label: 'Journaux', icon: Terminal },
          { id: 'hotspot', label: 'Hotspot', icon: Wifi },
        ].map((item) => {
          const Icon = item.icon;
          const active = activeTab === item.id;
          return (
            <button
              key={item.id}
              onClick={() => setActiveTab(item.id as NavTab)}
              className={`flex flex-col items-center gap-0.5 px-3 py-1 rounded-lg text-[10px] font-semibold transition-colors ${
                active ? 'text-pink-500' : 'text-slate-500 dark:text-slate-400'
              }`}
            >
              <Icon size={18} />
              <span>{item.label}</span>
            </button>
          );
        })}
      </nav>

      {/* ================================================================ */}
      {/* FOOTER                                                           */}
      {/* ================================================================ */}
      <footer className="max-w-6xl w-full mx-auto px-4 sm:px-6 pt-4 pb-6 text-center text-xs text-slate-400 dark:text-slate-500">
        XB TUNNEL Pro v{APP_VERSION} • Auto-Config Verrouillée • Powered by @kcorp-tech
      </footer>

      {/* ================================================================ */}
      {/* MODALS                                                           */}
      {/* ================================================================ */}

      {/* Settings Modal */}
      {showSettings && (
        <div className="fixed inset-0 z-50 bg-black/75 backdrop-blur-sm flex items-center justify-center p-4">
          <div className="w-full max-w-md rounded-3xl bg-white dark:bg-[#15101A] border border-pink-200 dark:border-pink-900/50 p-6 shadow-2xl space-y-4">
            <div className="flex items-center justify-between pb-3 border-b border-pink-100 dark:border-pink-950/60">
              <h3 className="text-base font-bold text-slate-900 dark:text-white">
                Paramètres XB TUNNEL Pro
              </h3>
              <button
                onClick={() => setShowSettings(false)}
                className="p-1.5 rounded-lg text-slate-400 hover:text-slate-900 dark:hover:text-white"
              >
                <X size={18} />
              </button>
            </div>

            <div className="space-y-3 text-xs">
              <div className="p-3.5 rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35 flex items-center justify-between">
                <span className="font-semibold text-slate-700 dark:text-slate-200">Mode Tunnel</span>
                <span className="font-mono font-bold text-pink-500">SSH - Payload Verrouillé</span>
              </div>

              <div className="p-3.5 rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35 flex items-center justify-between">
                <span className="font-semibold text-slate-700 dark:text-slate-200">ID Appareil</span>
                <button onClick={copyAppId} className="font-mono text-pink-500 font-bold hover:underline">
                  {installationId}
                </button>
              </div>

              <div className="p-3.5 rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35 flex items-center justify-between">
                <span className="font-semibold text-slate-700 dark:text-slate-200">Thème Pro Rose</span>
                <button
                  onClick={() => setIsDark(!isDark)}
                  className="px-3 py-1 rounded-lg bg-pink-500 text-white font-semibold"
                >
                  {isDark ? 'Obsidian Rose' : 'Pearl Rose'}
                </button>
              </div>

              <div className="p-3.5 rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35 space-y-1">
                <div className="flex items-center gap-1.5 font-bold text-slate-800 dark:text-slate-100">
                  <Info size={14} className="text-pink-500" />
                  <span>À propos</span>
                </div>
                <p className="text-slate-500 dark:text-slate-400">
                  XB TUNNEL v{APP_VERSION} • Client VPN auto-configuré avec remplacement serveur temps réel. Propulsé par @kcorp-tech.
                </p>
              </div>
            </div>
          </div>
        </div>
      )}

      {/* Notification Drawer */}
      {showNotificationDrawer && (
        <div className="fixed inset-0 z-50 bg-black/60 backdrop-blur-sm flex justify-end">
          <div className="w-full max-w-sm bg-white dark:bg-[#15101A] h-full border-l border-pink-200 dark:border-pink-900/40 p-5 flex flex-col">
            <div className="flex items-center justify-between pb-4 border-b border-pink-100 dark:border-pink-950/60">
              <h3 className="text-sm font-bold text-slate-900 dark:text-white">Notifications</h3>
              <button
                onClick={() => {
                  setNotifications((prev) => prev.map((n) => ({ ...n, isRead: true })));
                  setShowNotificationDrawer(false);
                }}
                className="p-1.5 rounded-lg text-slate-400 hover:text-slate-900 dark:hover:text-white"
              >
                <X size={18} />
              </button>
            </div>

            <div className="flex-1 overflow-y-auto py-4 space-y-3">
              {notifications.length === 0 ? (
                <p className="text-xs text-slate-400 text-center py-12">Aucune notification récente.</p>
              ) : (
                notifications.map((n) => (
                  <div
                    key={n.id}
                    className="p-3.5 rounded-xl bg-pink-50/70 dark:bg-[#0D0A11] border border-pink-200/70 dark:border-pink-900/35 space-y-1"
                  >
                    <div className="flex items-center justify-between text-xs font-bold text-pink-600 dark:text-pink-400">
                      <span>{n.title}</span>
                      <span className="text-[10px] font-mono text-slate-400">{n.timestamp}</span>
                    </div>
                    <p className="text-xs text-slate-600 dark:text-slate-300 leading-relaxed">{n.message}</p>
                  </div>
                ))
              )}
            </div>
          </div>
        </div>
      )}

      {/* Broadcast Modal */}
      {showBroadcastModal && activeBroadcast && (
        <div className="fixed inset-0 z-50 bg-black/75 backdrop-blur-sm flex items-center justify-center p-4">
          <div className="w-full max-w-md rounded-3xl bg-white dark:bg-[#15101A] border border-pink-500/40 p-6 shadow-2xl space-y-4">
            <div className="flex items-center gap-3">
              <div className="p-2.5 rounded-xl bg-pink-500/15 text-pink-500">
                <MessageCircle size={20} />
              </div>
              <h3 className="text-base font-bold text-slate-900 dark:text-white">{activeBroadcast.title}</h3>
            </div>
            <p className="text-xs text-slate-600 dark:text-slate-300 leading-relaxed">{activeBroadcast.message}</p>
            <div className="flex justify-end gap-2">
              {activeBroadcast.actionUrl && (
                <a
                  href={activeBroadcast.actionUrl}
                  target="_blank"
                  rel="noreferrer"
                  className="px-4 py-2 rounded-xl bg-pink-500/15 text-pink-500 text-xs font-semibold inline-flex items-center gap-1"
                >
                  <span>{activeBroadcast.actionLabel || 'Ouvrir'}</span>
                  <ExternalLink size={12} />
                </a>
              )}
              <button
                onClick={() => {
                  localStorage.setItem('xb_last_broadcast_seen', activeBroadcast.id);
                  setShowBroadcastModal(false);
                }}
                className="px-5 py-2 rounded-xl bg-gradient-to-r from-pink-500 to-rose-600 text-white text-xs font-bold"
              >
                Compris
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Update Modal */}
      {showUpdateModal && availableUpdate && (
        <div className="fixed inset-0 z-50 bg-black/75 backdrop-blur-sm flex items-center justify-center p-4">
          <div className="w-full max-w-md rounded-3xl bg-white dark:bg-[#15101A] border border-pink-500/40 p-6 shadow-2xl space-y-4">
            <div className="flex items-center gap-3">
              <div className="p-2.5 rounded-xl bg-pink-500/15 text-pink-500">
                <Download size={20} />
              </div>
              <div>
                <h3 className="text-base font-bold text-slate-900 dark:text-white">
                  Mise à jour XB TUNNEL v{availableUpdate.currentVersion}
                </h3>
                <p className="text-[11px] text-slate-400">{availableUpdate.releaseDate}</p>
              </div>
            </div>
            <p className="text-xs text-slate-600 dark:text-slate-300 whitespace-pre-line leading-relaxed">
              {availableUpdate.releaseNotes}
            </p>
            <div className="flex justify-end gap-2">
              {!availableUpdate.forceUpdate && (
                <button
                  onClick={() => {
                    sessionStorage.setItem(`ignored_update_${availableUpdate.currentVersion}`, 'true');
                    setShowUpdateModal(false);
                  }}
                  className="px-4 py-2 rounded-xl bg-slate-100 dark:bg-[#1E1626] text-xs font-semibold text-slate-600 dark:text-slate-300"
                >
                  Plus tard
                </button>
              )}
              <a
                href={availableUpdate.downloadUrl}
                target="_blank"
                rel="noreferrer"
                className="px-5 py-2 rounded-xl bg-gradient-to-r from-pink-500 to-rose-600 text-white text-xs font-bold inline-flex items-center gap-1.5"
              >
                <Download size={14} />
                <span>Télécharger l’APK</span>
              </a>
            </div>
          </div>
        </div>
      )}

      {/* Consumption 200MB Alert Modal */}
      {consumptionAlertData && (
        <div className="fixed inset-0 z-50 bg-black/75 backdrop-blur-sm flex items-center justify-center p-4">
          <div className="w-full max-w-sm rounded-3xl bg-white dark:bg-[#15101A] border border-pink-500/40 p-6 shadow-2xl space-y-4 text-center">
            <AlertTriangle size={32} className="mx-auto text-pink-500" />
            <h3 className="text-base font-bold text-slate-900 dark:text-white">Alerte Consommation</h3>
            <p className="text-xs text-slate-600 dark:text-slate-300 leading-relaxed">
              Vous venez de consommer 200 Mo (Total : {consumptionAlertData.consumedMb} Mo). Il reste{' '}
              <strong>{consumptionAlertData.remainingGb} Go</strong> ({consumptionAlertData.remainingMb} Mo).
            </p>
            <button
              onClick={() => setConsumptionAlertData(null)}
              className="w-full min-h-[40px] rounded-xl bg-gradient-to-r from-pink-500 to-rose-600 text-white text-xs font-bold"
            >
              OK
            </button>
          </div>
        </div>
      )}

      {/* Expiry Alert Modal */}
      {expiryAlertData && (
        <div className="fixed inset-0 z-50 bg-black/75 backdrop-blur-sm flex items-center justify-center p-4">
          <div className="w-full max-w-sm rounded-3xl bg-white dark:bg-[#15101A] border border-pink-500/40 p-6 shadow-2xl space-y-4 text-center">
            <Calendar size={32} className="mx-auto text-pink-500" />
            <h3 className="text-base font-bold text-slate-900 dark:text-white">Rappel d’expiration SSH</h3>
            <p className="text-xs text-slate-600 dark:text-slate-300 leading-relaxed">
              Votre compte SSH expire le <strong>{expiryAlertData.expiryDateFormatted}</strong> ({expiryAlertData.daysRemaining} jour(s) restant(s)).
            </p>
            <button
              onClick={() => setExpiryAlertData(null)}
              className="w-full min-h-[40px] rounded-xl bg-gradient-to-r from-pink-500 to-rose-600 text-white text-xs font-bold"
            >
              Compris
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
