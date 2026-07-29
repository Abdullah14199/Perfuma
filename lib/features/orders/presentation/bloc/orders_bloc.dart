import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/cancel_order_usecase.dart';
import '../../domain/usecases/get_orders_usecase.dart';
import '../../domain/usecases/place_order_usecase.dart';
import 'orders_event.dart';
import 'orders_state.dart';

class OrdersBloc extends Bloc<OrdersEvent, OrdersState> {
  final PlaceOrderUseCase placeOrderUseCase;
  final GetOrdersUseCase getOrdersUseCase;
  final CancelOrderUseCase cancelOrderUseCase;

  OrdersBloc({
    required this.placeOrderUseCase,
    required this.getOrdersUseCase,
    required this.cancelOrderUseCase,
  }) : super(const OrdersInitial()) {
    on<LoadOrders>(_onLoadOrders);
    on<PlaceOrder>(_onPlaceOrder);
    on<ResetOrderState>(_onReset);
    on<CancelOrder>(_onCancelOrder);
  }

  Future<void> _onLoadOrders(
    LoadOrders event,
    Emitter<OrdersState> emit,
  ) async {
    emit(const OrdersLoading());
    final result = await getOrdersUseCase(event.userId);
    result.fold(
      (failure) => emit(OrdersError(message: failure.message)),
      (orders) => emit(OrdersLoaded(orders: orders)),
    );
  }

  Future<void> _onPlaceOrder(
    PlaceOrder event,
    Emitter<OrdersState> emit,
  ) async {
    emit(const OrderPlacing());
    final result = await placeOrderUseCase(event.order);
    result.fold(
      (failure) => emit(OrderPlacingError(message: failure.message)),
      (id) => emit(OrderPlaced(orderId: id)),
    );
  }

  Future<void> _onCancelOrder(
    CancelOrder event,
    Emitter<OrdersState> emit,
  ) async {
    final result = await cancelOrderUseCase(event.orderId);
    result.fold(
      (failure) => emit(OrderCancelError(message: failure.message)),
      (_) => emit(OrderCancelled(orderId: event.orderId)),
    );
  }

  void _onReset(ResetOrderState event, Emitter<OrdersState> emit) {
    emit(const OrdersInitial());
  }
}
