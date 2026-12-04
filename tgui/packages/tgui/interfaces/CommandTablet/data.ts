import type { BooleanLike } from 'tgui-core/react';

export type Entry = {
  id: string;
  name: string;
};

export type OrderSource = Entry & { supplierRole?: string };

export type Budget = OrderSource & {
  balance: number;
  reserved: number;
  available: number;
  canSpend: BooleanLike;
};

export type CrewMember = Entry & {
  rank: string;
  canTask?: BooleanLike;
};

export type Role = Entry & {
  canAssign?: BooleanLike;
  holder?: string;
  holderName?: string;
  members?: Entry[];
};

export type Device = Entry & {
  owner: string;
  frozen: BooleanLike;
};

export type Task = {
  id: string;
  title: string;
  description: string;
  status: string;
  author: string;
  target: string;
  assignees?: Entry[];
  comment?: string;
  priority?: string;
  deadline?: string;
  history?: HistoryEntry[];
  canReport: BooleanLike;
  canClose: BooleanLike;
};

export type Order = {
  id: string;
  title: string;
  count: number;
  purchased: number;
  delivered: number;
  received: number;
  status: string;
  department: string;
  departmentId: string;
  supplier?: string;
  supplierName?: string;
  destination: string;
  recipientName?: string;
  requesterName?: string;
  rejectionComment?: string;
  reason?: string;
  hub?: string;
  pack?: string;
  unitPrice?: number;
  total?: number;
  expires?: string;
  pickups?: OrderPickup[];
  canReview?: BooleanLike;
  canAccept?: BooleanLike;
  canDecline?: BooleanLike;
  canFulfill?: BooleanLike;
  canPropose: BooleanLike;
  canApprove: BooleanLike;
  canCancel: BooleanLike;
  canDispatch: BooleanLike;
  canReceive: BooleanLike;
};

export type OrderPickup = {
  id: string;
  hub: string;
  pack: string;
  remaining: number;
  revision: number;
};

export function orderActionLabel(order: Order) {
  if (order.canReview) return 'Согласовать заявку';
  if (order.canAccept) return 'Рассмотреть заявку';
  if (order.canFulfill) return 'Отметить готовность';
  if (order.canReceive) return 'Подтвердить получение';
  if (order.canApprove) return 'Утвердить цену';
  if (order.canPropose && order.status === 'submitted')
    return 'Подобрать товар';
  if (order.canDispatch) return 'Отметить доставку';
}

export type HistoryEntry = {
  id?: string;
  time: string;
  type: string;
  amount?: number;
  reason: string;
  balance?: number;
  actor?: string;
  from?: string;
  to?: string;
  account?: string;
  reference?: string;
};

export type CommandData = {
  viewPage?: string;
  deviceId?: string;
  memberId?: string;
  pda: BooleanLike;
  portable: BooleanLike;
  frozen: BooleanLike;
  authenticated: BooleanLike;
  canUseActingCode?: BooleanLike;
  role?: string;
  roleLabel?: string;
  canWrite: BooleanLike;
  canAdmin: BooleanLike;
  canCargo: BooleanLike;
  cargoLogistics?: BooleanLike;
  adjunct: BooleanLike;
  notice?: string;
  noticeKind?: 'bad' | 'good';
  budgets: Budget[];
  transferBudgets?: Entry[];
  requestDepartments?: OrderSource[];
  suppliers?: Entry[];
  orderReply?: { requestId: string; orderId?: string | null };
  crew: CrewMember[];
  roles: Role[];
  devices: Device[];
  tasks: Task[];
  orders: Order[];
  history: HistoryEntry[];
  catalog?: Entry[];
  catalogHub?: string;
  hubs?: Entry[];
};

export const taskStates: Record<string, [string, string?]> = {
  new: ['Назначено', 'label'],
  working: ['В работе', 'primary'],
  blocked: ['Есть препятствие', 'bad'],
  review: ['На проверке', 'average'],
  closed: ['Закрыто', 'good'],
  canceled: ['Отменено', 'label'],
};

export const orderStates: Record<string, [string, string?]> = {
  department_review: ['На согласовании у главы', 'average'],
  awaiting_supplier: ['Ожидает исполнителя', 'average'],
  in_progress: ['В работе', 'primary'],
  submitted: ['Отправлена', 'label'],
  proposed: ['На согласовании цены', 'average'],
  approved: ['Согласована', 'good'],
  purchased: ['Закупается', 'primary'],
  ready: ['Готова к выдаче', 'primary'],
  received: ['Выдана', 'good'],
  rejected: ['Отклонена', 'bad'],
  supplier_declined: ['Отказ исполнителя', 'bad'],
  canceled: ['Отменена', 'label'],
};

export function wholeNumber(value: string, max = 10_000_000) {
  const parsed = Number(value);
  return /^\d+$/.test(value) && parsed >= 1 && parsed <= max
    ? parsed
    : undefined;
}
