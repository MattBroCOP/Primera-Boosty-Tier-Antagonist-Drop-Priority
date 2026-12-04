import { useEffect, useMemo, useRef, useState } from 'react';
import {
  Box,
  Button,
  Divider,
  Icon,
  Input,
  LabeledList,
  Section,
  Stack,
} from 'tgui-core/components';
import { useBackend } from '../../backend';
import {
  type CommandData,
  type Entry,
  type Order,
  type OrderSource,
  orderActionLabel,
  orderStates,
  wholeNumber,
} from './data';
import { Credits, crewOption, EntrySelect, Status } from './Fields';
import { useReturnScroll } from './useReturnScroll';

const cargo = { id: 'CAR', name: 'Снабжение' };
const orderFilters = [
  { id: '', name: 'Все состояния' },
  ...Object.entries(orderStates).map(([id, [name]]) => ({ id, name })),
];
const cargoOrderFilters = [
  orderFilters[0],
  { id: 'to_buy', name: 'К закупке' },
  { id: 'to_deliver', name: 'К доставке' },
  ...orderFilters.slice(1),
];
const queueLabels = {
  all: 'Все',
  incoming: 'Входящие',
  outgoing: 'Исходящие',
  pending: 'Требуют решения',
};
type Queue = keyof typeof queueLabels;
const emptyQueues: Record<Queue, string> = {
  all: 'Заявок за смену пока нет.',
  incoming: 'Вашему отделу пока ничего не заказали.',
  outgoing: 'Ваш отдел пока не отправлял заявок.',
  pending: 'Сейчас ни одна заявка не требует вашего решения.',
};

export function Orders(props: {
  reference?: string;
  decisionOnly?: boolean;
  create?: boolean;
  openHistory?: (reference: string) => void;
}) {
  const { data } = useBackend<CommandData>();
  const { orders = [], budgets = [], pda, requestDepartments } = data;
  const cargoView = !!(data.canCargo || data.cargoLogistics);
  const [filter, setFilter] = useState('');
  const [queue, setQueue] = useState<Queue>(
    props.decisionOnly ? 'pending' : 'all',
  );
  const [search, setSearch] = useState('');
  const [selected, setSelected] = useState(props.reference ?? '');
  const [creating, setCreating] = useState(!!props.create);
  const sources = useMemo(
    () =>
      pda
        ? (requestDepartments ?? [])
        : budgets.filter((budget) => budget.canSpend),
    [pda, requestDepartments, budgets],
  );
  const queues = useMemo(() => {
    const accounts = new Set(sources.map((source) => source.id));
    const all = [...orders].sort((a, b) => Number(b.id) - Number(a.id));
    return {
      all,
      incoming: all.filter(
        (row) =>
          (row.supplier || cargo.id) === data.role &&
          row.status !== 'department_review' &&
          row.status !== 'rejected',
      ),
      outgoing: all.filter((row) => accounts.has(row.departmentId)),
      pending: all.filter(orderActionLabel),
    };
  }, [orders, data.role, sources]);
  const visible = useMemo(() => {
    const query = search.trim().toLowerCase();
    return queues[queue].filter((row) => {
      if (
        query &&
        ![
          `№${row.id}`,
          row.title,
          row.department,
          row.supplierName || cargo.name,
        ].some((value) => value.toLowerCase().includes(query))
      )
        return false;
      switch (filter) {
        case 'to_buy':
          return row.status === 'approved' && row.purchased < row.count;
        case 'to_deliver':
          return row.purchased > row.delivered;
        default:
          return !filter || row.status === filter;
      }
    });
  }, [queues, queue, filter, search]);
  const order = orders.find((order) => order.id === selected);
  const canCreate =
    !!(pda || data.canWrite) && !data.adjunct && sources.length > 0;
  const savePosition = useReturnScroll(
    creating && canCreate ? 'create' : order?.id,
  );
  const availableQueues: Queue[] = ['all'];
  if (!data.adjunct) availableQueues.push('pending');
  if (!pda && !data.adjunct) {
    if (data.suppliers?.some((supplier) => supplier.id === data.role)) {
      availableQueues.push('incoming');
    }
    if (sources.length) availableQueues.push('outgoing');
  }

  if (creating && canCreate) {
    return (
      <OrderForm
        sources={sources}
        close={() => setCreating(false)}
        openOrder={setSelected}
      />
    );
  }
  if (order) {
    return (
      <OrderDetail
        key={order.id}
        order={order}
        close={() => setSelected('')}
        openHistory={props.openHistory}
      />
    );
  }

  return (
    <Section
      title={pda && !cargoView ? 'Мои заявки и грузы' : 'Заявки отделов'}
      buttons={
        canCreate && (
          <Button
            className="CommandTablet__primary"
            icon="plus"
            id="tablet-create-order"
            onClick={(event) => {
              savePosition(event.currentTarget);
              setCreating(true);
            }}
          >
            Новая заявка
          </Button>
        )
      }
    >
      {availableQueues.length > 1 && (
        <Box mb={1}>
          {availableQueues.map((key) => (
            <Button
              key={key}
              icon={
                key === 'pending' && queues.pending.length > 0
                  ? 'clock'
                  : undefined
              }
              selected={queue === key}
              onClick={() => setQueue(key)}
            >
              {queueLabels[key]} · {queues[key].length}
            </Button>
          ))}
        </Box>
      )}
      {orders.length > 0 && (
        <Stack mb={1} align="center" wrap="wrap">
          <Stack.Item grow basis="16rem">
            <Input
              fluid
              aria-label="Поиск заявок"
              placeholder="Название, номер или отдел"
              value={search}
              onChange={setSearch}
            />
          </Stack.Item>
          <Stack.Item width={16} maxWidth="100%">
            <EntrySelect
              options={cargoView ? cargoOrderFilters : orderFilters}
              value={filter}
              onChange={setFilter}
              placeholder="Все состояния"
            />
          </Stack.Item>
        </Stack>
      )}
      {!visible.length ? (
        <Box color="label">
          {filter || search.trim()
            ? 'По заданным условиям заявок нет.'
            : emptyQueues[queue]}
          {!!(filter || search.trim()) && (
            <Button
              ml={1}
              onClick={() => {
                setFilter('');
                setSearch('');
              }}
            >
              Сбросить поиск и статус
            </Button>
          )}
        </Box>
      ) : (
        <Box>
          {visible.map((row) => (
            <button
              type="button"
              key={row.id}
              className="CommandTabletOps__orderRow candystripe"
              aria-label={`Открыть заявку №${row.id} · ${row.title}`}
              id={`tablet-order-${row.id}`}
              onClick={(event) => {
                savePosition(event.currentTarget);
                setSelected(row.id);
              }}
            >
              <span className="CommandTabletOps__orderInfo">
                <strong>
                  {row.title} · {row.count} шт.
                </strong>
                <span className="CommandTabletOps__orderMeta">
                  №{row.id} · {row.department} <Icon name="arrow-right" />{' '}
                  {row.supplierName || cargo.name}
                </span>
                {cargoView && (!row.supplier || row.supplier === cargo.id) && (
                  <CargoRoute order={row} />
                )}
              </span>
              <span>
                <Status value={row.status} states={orderStates} />
                <span className="CommandTabletOps__orderMeta">
                  {orderActionLabel(row)}
                </span>
              </span>
              <span>
                Открыть <Icon name="chevron-right" />
              </span>
            </button>
          ))}
        </Box>
      )}
    </Section>
  );
}

function CargoRoute({ order }: { order: Order }) {
  const toBuy = order.count - order.purchased;
  return (
    <span className="CommandTabletOps__pickup">
      {order.status === 'approved' && !!order.hub && toBuy > 0 && (
        <span>
          Закупить {toBuy} шт. · {order.pack} · {order.hub}
        </span>
      )}
      {order.pickups?.map((pickup) => (
        <span key={pickup.id}>
          Забрать {pickup.remaining} шт. · {pickup.pack} · {pickup.hub}
        </span>
      ))}
      <span className="CommandTabletOps__orderMeta">
        Выдача · {order.destination}
        {order.recipientName && ` · ${order.recipientName}`}
      </span>
    </span>
  );
}

function OrderForm(props: {
  sources: OrderSource[];
  close: () => void;
  openOrder: (id: string) => void;
}) {
  const { act, data } = useBackend<CommandData>();
  const { crew = [], pda, orderReply } = data;
  const { sources, close, openOrder } = props;
  const [department, setDepartment] = useState(sources[0]?.id ?? '');
  const [supplier, setSupplier] = useState(cargo.id);
  const [title, setTitle] = useState('');
  const [count, setCount] = useState('1');
  const [destination, setDestination] = useState('');
  const [reason, setReason] = useState('');
  const [recipient, setRecipient] = useState('');
  const [requestId, setRequestId] = useState('');
  const quantity = wholeNumber(count, 100);
  const source = sources.find((entry) => entry.id === department);
  const suppliers = (data.suppliers ?? [cargo]).filter(
    (entry) => entry.id === cargo.id || entry.id !== source?.supplierRole,
  );
  const recipients = crew.filter((entry) => entry.canTask).map(crewOption);
  const waiting = !!requestId && requestId !== orderReply?.requestId;
  const cargoOrder = supplier === cargo.id;

  useEffect(() => {
    if (
      requestId &&
      requestId === orderReply?.requestId &&
      orderReply.orderId
    ) {
      openOrder(orderReply.orderId);
      close();
    }
  }, [requestId, orderReply, openOrder, close]);

  return (
    <Section
      title="Новая заявка"
      buttons={
        <Button icon="arrow-left" onClick={props.close}>
          К заявкам
        </Button>
      }
    >
      <LabeledList>
        <LabeledList.Item label="Заказчик">
          {sources.length === 1 ? (
            cargoOrder ? (
              source?.name
            ) : (
              (data.suppliers?.find(
                (entry) => entry.id === source?.supplierRole,
              )?.name ?? source?.name)
            )
          ) : (
            <EntrySelect
              options={sources}
              value={department}
              onChange={(id) => {
                setDepartment(id);
                if (
                  sources.find((entry) => entry.id === id)?.supplierRole ===
                  supplier
                ) {
                  setSupplier(cargo.id);
                }
              }}
              placeholder="Выберите отдел заказчика"
            />
          )}
        </LabeledList.Item>
        <LabeledList.Item label="Исполнитель">
          <EntrySelect
            options={suppliers}
            value={supplier}
            onChange={setSupplier}
            placeholder="Выберите отдел-исполнитель"
          />
          <Box color="label" mt={0.5} mb={0.5}>
            {cargoOrder
              ? 'Снабжение подберёт товар в торговом узле и предложит цену.'
              : 'Отдел изготовит или выдаст товар из своих запасов. Оплата не требуется.'}
          </Box>
        </LabeledList.Item>
        <LabeledList.Item label="Товар">
          <Input
            autoFocus
            fluid
            maxLength={120}
            value={title}
            onChange={setTitle}
            placeholder="Название товара"
          />
        </LabeledList.Item>
        <LabeledList.Item label="Количество">
          <Input
            width={12}
            value={count}
            onChange={setCount}
            placeholder="От 1 до 100"
          />
        </LabeledList.Item>
        <LabeledList.Item label="Место выдачи">
          <Input
            fluid
            maxLength={120}
            value={destination}
            onChange={setDestination}
            placeholder="Где получить заказ"
          />
        </LabeledList.Item>
        <LabeledList.Item label="Основание">
          <Input
            fluid
            maxLength={400}
            value={reason}
            onChange={setReason}
            placeholder="Для какой работы нужен товар (необязательно)"
          />
        </LabeledList.Item>
        {!pda && recipients.length > 0 && (
          <LabeledList.Item label="Получатель">
            <EntrySelect
              options={[{ id: '', name: 'Без назначения' }, ...recipients]}
              value={recipient}
              onChange={setRecipient}
              placeholder="Без назначения"
              search
            />
          </LabeledList.Item>
        )}
      </LabeledList>
      <Box mt={1}>
        <Button
          className="CommandTablet__primary"
          icon="paper-plane"
          disabled={
            !title.trim() ||
            !quantity ||
            !destination.trim() ||
            !source ||
            !suppliers.some((entry) => entry.id === supplier) ||
            waiting
          }
          onClick={() => {
            const id = `${Date.now()}-${Math.random().toString(36).slice(2)}`;
            setRequestId(id);
            act('create_order', {
              requestId: id,
              title: title.trim(),
              count: quantity,
              destination: destination.trim(),
              reason: reason.trim(),
              department,
              supplier,
              recipient: recipient || undefined,
            });
          }}
        >
          {waiting
            ? 'Отправляем…'
            : pda
              ? 'На согласование главе'
              : 'Отправить заявку'}
        </Button>
      </Box>
    </Section>
  );
}

function OrderDetail(props: {
  order: Order;
  close: () => void;
  openHistory?: (reference: string) => void;
}) {
  const { order, close, openHistory } = props;
  const { act, data } = useBackend<CommandData>();
  const [proposing, setProposing] = useState(false);
  const [comment, setComment] = useState('');
  const [enteredCount, setCount] = useState<string>();
  const [pickupId, setPickupId] = useState('');
  const pickups = order.pickups ?? [];
  const pickup =
    pickups.length === 1
      ? pickups[0]
      : pickups.find((entry) => entry.id === pickupId);
  const editable = !data.adjunct;
  const offer = editable && order.canPropose;
  const savePosition = useReturnScroll(
    offer && proposing ? 'proposal' : undefined,
  );
  const reviewable = editable && order.canReview;
  const approvable = editable && order.canApprove;
  const cancelable = editable && order.canCancel;
  const dispatchable = editable && order.canDispatch;
  const receivable = editable && order.canReceive;
  const canAccept = editable && order.canAccept;
  const canDecline = editable && order.canDecline;
  const canFulfill = editable && order.canFulfill;
  const cargoOrder = !order.supplier || order.supplier === cargo.id;
  const deliverable = pickups.length
    ? (pickup?.remaining ?? 0)
    : order.purchased - order.delivered;
  const acceptable = order.delivered - order.received;
  const count =
    enteredCount ?? (cargoOrder ? '1' : String(Math.max(1, acceptable)));
  const quantity = wholeNumber(count);
  const available = data.budgets?.find(
    (budget) => budget.id === order.departmentId,
  )?.available;
  const insufficient =
    available != null && order.total != null && order.total > available;

  if (offer && proposing) {
    return <ProposalForm order={order} close={() => setProposing(false)} />;
  }

  return (
    <Stack vertical>
      <Stack.Item>
        <Section
          title={`Заявка №${order.id}`}
          buttons={
            <>
              {!!openHistory && (
                <Button
                  icon="clock-rotate-left"
                  onClick={() => openHistory(order.id)}
                >
                  Журнал
                </Button>
              )}
              <Button icon="arrow-left" onClick={close}>
                К заявкам
              </Button>
            </>
          }
        >
          <Stack align="baseline" wrap="wrap" mb={1}>
            <Stack.Item grow basis="16rem">
              <Box bold fontSize="1.35rem" style={{ overflowWrap: 'anywhere' }}>
                {order.title} · {order.count} шт.
              </Box>
            </Stack.Item>
            <Stack.Item>
              <Status value={order.status} states={orderStates} />
            </Stack.Item>
          </Stack>
          <Box className="CommandTabletOps__route" mb={1}>
            <Box>
              <Box color="label">Заказчик</Box>
              {order.department}
            </Box>
            <Icon name="arrow-right" color="label" />
            <Box>
              <Box color="label">Исполнитель</Box>
              {order.supplierName || cargo.name}
            </Box>
          </Box>
          <LabeledList>
            {!!order.rejectionComment && (
              <LabeledList.Item label="Причина отказа">
                {order.rejectionComment}
              </LabeledList.Item>
            )}
            {!!order.requesterName && (
              <LabeledList.Item label="Заявитель">
                {order.requesterName}
              </LabeledList.Item>
            )}
            <LabeledList.Item label="Место выдачи">
              {order.destination}
            </LabeledList.Item>
            {!!order.recipientName && (
              <LabeledList.Item label="Получатель">
                {order.recipientName}
              </LabeledList.Item>
            )}
            {!!order.reason && (
              <LabeledList.Item label="Основание">
                {order.reason}
              </LabeledList.Item>
            )}
          </LabeledList>
          <Divider />
          <Stack justify="space-between" wrap="wrap">
            {cargoOrder && (
              <Stack.Item>
                Куплено{' '}
                <Box inline bold>
                  {order.purchased}
                </Box>
              </Stack.Item>
            )}
            <Stack.Item>
              {cargoOrder ? 'Доставлено' : 'Подготовлено'}{' '}
              <Box inline bold>
                {order.delivered}
              </Box>
            </Stack.Item>
            <Stack.Item>
              Получено{' '}
              <Box inline bold>
                {order.received}
              </Box>
            </Stack.Item>
          </Stack>
        </Section>
      </Stack.Item>
      {pickups.length > 0 && (
        <Stack.Item>
          <Section title="Забрать с выходной площадки узла">
            <LabeledList>
              {pickups.map((entry) => (
                <LabeledList.Item key={entry.id} label={entry.hub}>
                  {entry.pack} · {entry.remaining} шт.
                </LabeledList.Item>
              ))}
            </LabeledList>
          </Section>
        </Stack.Item>
      )}
      {!!order.hub && (
        <Stack.Item>
          <Section title="Предложение снабжения">
            <LabeledList>
              <LabeledList.Item label="Торговый узел">
                {order.hub}
              </LabeledList.Item>
              {!!order.pack && (
                <LabeledList.Item label="Позиция">
                  {order.pack}
                </LabeledList.Item>
              )}
              {order.unitPrice != null && (
                <LabeledList.Item label="Цена за единицу">
                  <Credits value={order.unitPrice} />
                </LabeledList.Item>
              )}
              {order.total != null && (
                <LabeledList.Item label="Лимит закупки">
                  <Credits value={order.total} />
                </LabeledList.Item>
              )}
              {!!order.expires && (
                <LabeledList.Item label="Действует до">
                  {order.expires}
                </LabeledList.Item>
              )}
              {!!approvable && available != null && (
                <LabeledList.Item label="Свободно на счёте">
                  <Credits value={available} />
                </LabeledList.Item>
              )}
            </LabeledList>
          </Section>
        </Stack.Item>
      )}
      {!!(
        offer ||
        reviewable ||
        approvable ||
        cancelable ||
        dispatchable ||
        receivable ||
        canAccept ||
        canDecline ||
        canFulfill
      ) && (
        <Stack.Item>
          <Section
            title={
              canAccept || canDecline
                ? 'Ответ исполнителя'
                : canFulfill
                  ? 'Подготовка к выдаче'
                  : receivable || dispatchable
                    ? 'Передача груза'
                    : reviewable || approvable || offer
                      ? 'Согласование'
                      : 'Отмена заявки'
            }
          >
            {!!canAccept && (
              <Button
                className="CommandTablet__primary"
                icon="check"
                onClick={() => act('accept_order', { id: order.id })}
              >
                Принять в работу
              </Button>
            )}
            {!!canFulfill && (
              <Button
                className="CommandTablet__primary"
                icon="box-open"
                onClick={() => act('fulfill_order', { id: order.id })}
              >
                Готово к выдаче · {order.count} шт.
              </Button>
            )}
            {!!offer && (
              <Button
                className={
                  order.status === 'submitted'
                    ? 'CommandTablet__primary'
                    : undefined
                }
                icon="file-invoice"
                id="tablet-prepare-proposal"
                onClick={(event) => {
                  savePosition(event.currentTarget);
                  setProposing(true);
                }}
              >
                Подготовить предложение
              </Button>
            )}
            {!!approvable && (
              <Button.Confirm
                className="CommandTablet__primary"
                icon="check"
                disabled={insufficient}
                confirmContent="Утвердить и зарезервировать"
                onClick={() => act('approve_order', { id: order.id })}
              >
                Утвердить предложение
              </Button.Confirm>
            )}
            {!!approvable && insufficient && (
              <Box color="bad" mt={0.75}>
                На счёте недостаточно свободных средств для резерва.
              </Box>
            )}
            {!!reviewable && (
              <Button
                className="CommandTablet__primary"
                icon="check"
                onClick={() =>
                  act('review_order', { id: order.id, approve: true })
                }
              >
                Согласовать и отправить исполнителю
              </Button>
            )}
            {!!dispatchable && pickups.length > 1 && (
              <EntrySelect
                options={pickups.map((entry) => ({
                  id: entry.id,
                  name: `${entry.hub} · ${entry.pack} · ${entry.remaining} шт.`,
                }))}
                value={pickupId}
                onChange={setPickupId}
                placeholder="Выберите партию для доставки"
              />
            )}
            {!!(dispatchable || receivable) && (
              <Box mt={1}>
                <Box inline mr={1} color="label">
                  Количество, шт.
                </Box>
                <Input width={6} value={count} onChange={setCount} />
                {!!dispatchable && (
                  <Button
                    className={
                      receivable ? undefined : 'CommandTablet__primary'
                    }
                    icon="truck"
                    ml={1}
                    disabled={!quantity || quantity > deliverable}
                    onClick={() =>
                      act('dispatch_order', {
                        id: order.id,
                        count: quantity,
                        pickup: pickup?.id,
                        expectedRevision: pickup?.revision,
                      })
                    }
                  >
                    Отметить доставку
                  </Button>
                )}
                {!!receivable && (
                  <Button
                    className="CommandTablet__primary"
                    icon="box-open"
                    ml={1}
                    disabled={!quantity || quantity > acceptable}
                    onClick={() =>
                      act('receive_order', {
                        id: order.id,
                        count: quantity,
                        expectedReceived: order.received,
                      })
                    }
                  >
                    Подтвердить получение
                  </Button>
                )}
              </Box>
            )}
            {!!(cancelable || approvable || reviewable || canDecline) && (
              <Box mt={1}>
                <Input
                  width={20}
                  maxWidth="100%"
                  maxLength={400}
                  value={comment}
                  onChange={setComment}
                  placeholder={
                    reviewable || canDecline
                      ? 'Причина отказа'
                      : 'Причина пересмотра или отмены'
                  }
                />
                {!!(reviewable || canDecline) && (
                  <Button.Confirm
                    icon="xmark"
                    ml={1}
                    color="bad"
                    disabled={!comment.trim()}
                    confirmContent="Подтвердить отказ"
                    onClick={() =>
                      canDecline
                        ? act('decline_order', {
                            id: order.id,
                            comment: comment.trim(),
                          })
                        : act('review_order', {
                            id: order.id,
                            approve: false,
                            comment: comment.trim(),
                          })
                    }
                  >
                    Отклонить заявку
                  </Button.Confirm>
                )}
                {!!approvable && (
                  <Button
                    icon="rotate-left"
                    ml={1}
                    disabled={!comment.trim()}
                    onClick={() =>
                      act('return_order', {
                        id: order.id,
                        comment: comment.trim(),
                      })
                    }
                  >
                    Вернуть на согласование
                  </Button>
                )}
                {!!cancelable && (
                  <Button.Confirm
                    icon="xmark"
                    ml={1}
                    color="bad"
                    disabled={!comment.trim()}
                    confirmContent="Подтвердить отмену"
                    onClick={() =>
                      act('cancel_order', {
                        id: order.id,
                        comment: comment.trim(),
                      })
                    }
                  >
                    {cargoOrder ? 'Отменить остаток' : 'Отменить заявку'}
                  </Button.Confirm>
                )}
              </Box>
            )}
          </Section>
        </Stack.Item>
      )}
    </Stack>
  );
}

function ProposalForm(props: { order: Order; close: () => void }) {
  const { order, close } = props;
  const { act, data } = useBackend<CommandData>();
  const { hubs = [] } = data;
  const [hub, setHub] = useState('');
  const [pack, setPack] = useState('');
  const [price, setPrice] = useState('');
  const [duration, setDuration] = useState('10');
  const hasHub = hubs.some((entry) => entry.id === hub);
  const catalogReady = hasHub && data.catalogHub === hub;
  const catalog = catalogReady ? (data.catalog ?? []) : [];
  const unitPrice = wholeNumber(price);
  const minutes = wholeNumber(duration, 60);
  const valid =
    catalog.some((entry) => entry.id === pack) &&
    unitPrice !== undefined &&
    !!minutes;

  return (
    <Section
      title={`Предложение по заявке №${order.id}`}
      buttons={
        <Button icon="arrow-left" onClick={close}>
          К заявке
        </Button>
      }
    >
      <Box bold mb={1}>
        {order.title} · {order.count - order.purchased} шт. к закупке
      </Box>
      <LabeledList>
        <LabeledList.Item label="Торговый узел">
          <EntrySelect
            options={hubs}
            value={hub}
            onChange={(nextHub) => {
              if (nextHub !== hub) {
                setHub(nextHub);
                setPack('');
              }
              act('select_catalog_hub', { hub: nextHub });
            }}
            placeholder={hubs.length ? 'Выберите узел' : 'Нет доступных узлов'}
          />
        </LabeledList.Item>
        <LabeledList.Item label="Позиция каталога">
          {catalog.length ? (
            <CatalogSelect
              key={hub}
              options={catalog}
              value={pack}
              onChange={setPack}
            />
          ) : (
            <Box color="label">
              <span role="status">
                {!hasHub
                  ? 'Выберите торговый узел'
                  : catalogReady
                    ? 'В этом узле нет доступных товаров'
                    : 'Загружаем каталог узла…'}
              </span>
            </Box>
          )}
        </LabeledList.Item>
        <LabeledList.Item label="Лимит за единицу, кр.">
          <Input width={12} value={price} onChange={setPrice} />
        </LabeledList.Item>
        <LabeledList.Item label="Срок действия, мин.">
          <Input
            width={12}
            value={duration}
            onChange={setDuration}
            placeholder="До 60 минут"
          />
        </LabeledList.Item>
      </LabeledList>
      <Box mt={1}>
        <Button
          className="CommandTablet__primary"
          icon="paper-plane"
          disabled={!valid}
          onClick={() => {
            act('propose_order', {
              id: order.id,
              hub,
              pack,
              unitPrice,
              minutes,
            });
            close();
          }}
        >
          Отправить на согласование
        </Button>
      </Box>
    </Section>
  );
}

function CatalogSelect(props: {
  options: Entry[];
  value: string;
  onChange: (value: string) => void;
}) {
  const { options, value, onChange } = props;
  const inputRef = useRef<HTMLInputElement>(null);
  const [searching, setSearching] = useState(false);
  const [query, setQuery] = useState('');
  const selected = options.find((entry) => entry.id === value);
  const results = useMemo(() => {
    const term = query.trim().toLowerCase();
    return options.filter((entry) => entry.name.toLowerCase().includes(term));
  }, [options, query]);

  function closeSearch() {
    setSearching(false);
    setQuery('');
  }

  function choose(entry: Entry) {
    onChange(entry.id);
    closeSearch();
  }

  return (
    <div
      onBlur={(event) => {
        if (!event.currentTarget.contains(event.relatedTarget)) {
          closeSearch();
        }
      }}
      onFocus={(event) => {
        if (event.target === inputRef.current) {
          setSearching(true);
        }
      }}
    >
      <Input
        ref={inputRef}
        aria-label="Поиск по каталогу узла"
        alwaysUpdate
        fluid
        placeholder={selected?.name ?? 'Найти товар'}
        value={searching ? query : (selected?.name ?? '')}
        onChange={setQuery}
        onEnter={() => {
          if (searching && results[0]) {
            choose(results[0]);
          }
        }}
      />
      {searching && (
        <Box
          mt={0.5}
          height={Math.min(options.length, 5) * 1.8}
          style={{ overflowY: 'auto' }}
        >
          {results.length ? (
            results.map((entry) => (
              <Button
                key={entry.id}
                fluid
                compact
                selected={entry.id === value}
                onClick={() => choose(entry)}
              >
                {entry.name}
              </Button>
            ))
          ) : (
            <Box color="label">
              <span role="status">По вашему запросу ничего не найдено</span>
            </Box>
          )}
        </Box>
      )}
    </div>
  );
}
