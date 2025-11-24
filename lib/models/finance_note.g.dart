// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'finance_note.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class FinanceNoteAdapter extends TypeAdapter<FinanceNote> {
  @override
  final int typeId = 0;

  @override
  FinanceNote read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return FinanceNote(
      title: fields[0] as String,
      tag: fields[1] as String,
      createdAt: fields[2] as DateTime,
      amount: fields[3] as double?,
      reminderDate: fields[4] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, FinanceNote obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.title)
      ..writeByte(1)
      ..write(obj.tag)
      ..writeByte(2)
      ..write(obj.createdAt)
      ..writeByte(3)
      ..write(obj.amount)
      ..writeByte(4)
      ..write(obj.reminderDate);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FinanceNoteAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
