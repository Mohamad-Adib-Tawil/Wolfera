import 'package:equatable/equatable.dart';
import 'package:wolfera/features/car_stores/domain/entities/car_publisher.dart';

class CarPublishersPage extends Equatable {
  const CarPublishersPage({
    required this.items,
    required this.totalCount,
    required this.hasMore,
  });

  final List<CarPublisher> items;
  final int totalCount;
  final bool hasMore;

  @override
  List<Object?> get props => [items, totalCount, hasMore];
}
