import 'package:flutter/material.dart';
import 'dart:io';

enum DraggableType { text, image }

class DraggableItemData {
  final String id;
  DraggableType type;
  String? text;
  String? imagePath;
  Offset position;
  double scale;
  Color color;
  double fontSize;

  DraggableItemData({
    required this.id,
    required this.type,
    this.text,
    this.imagePath,
    this.position = const Offset(100, 100),
    this.scale = 1.0,
    this.color = Colors.black,
    this.fontSize = 24.0,
  });
}

class DraggableItemWidget extends StatefulWidget {
  final DraggableItemData data;
  final VoidCallback onRemove;
  final ValueChanged<Offset> onPositionChanged;
  final ValueChanged<double> onScaleChanged;
  final VoidCallback onTap;

  const DraggableItemWidget({
    super.key,
    required this.data,
    required this.onRemove,
    required this.onPositionChanged,
    required this.onScaleChanged,
    required this.onTap,
  });

  @override
  State<DraggableItemWidget> createState() => _DraggableItemWidgetState();
}

class _DraggableItemWidgetState extends State<DraggableItemWidget> {
  late Offset _position;
  late double _currentScale;
  double _baseScale = 1.0;

  @override
  void initState() {
    super.initState();
    _position = widget.data.position;
    _currentScale = widget.data.scale;
  }

  @override
  void didUpdateWidget(DraggableItemWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.data.position != oldWidget.data.position) {
      _position = widget.data.position;
    }
    if (widget.data.scale != oldWidget.data.scale) {
      _currentScale = widget.data.scale;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: _position.dx,
      top: _position.dy,
      child: GestureDetector(
        onTap: widget.onTap,
        onScaleStart: (details) {
          _baseScale = _currentScale;
        },
        onScaleUpdate: (details) {
          setState(() {
            // Pan updates
            if (details.pointerCount == 1) {
               _position += details.focalPointDelta;
               widget.onPositionChanged(_position);
            } else {
               // Scale updates (only for images, but can apply to text if we want)
               if (widget.data.type == DraggableType.image) {
                 _currentScale = (_baseScale * details.scale).clamp(0.1, 5.0);
                 widget.onScaleChanged(_currentScale);
               } else if (widget.data.type == DraggableType.text) {
                 // For text, modify font size instead of generic scale multiplier
                 // Let's modify scale property and keep font size fixed, or modify fontSize.
                 _currentScale = (_baseScale * details.scale).clamp(0.5, 3.0);
                 widget.onScaleChanged(_currentScale); 
               }
            }
          });
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: EdgeInsets.zero,
              decoration: BoxDecoration(
                color: Colors.blueAccent.withAlpha(20), // Slight background to show draggable area without borders
              ),
              child: widget.data.type == DraggableType.text
                  ? Text(
                      widget.data.text ?? '',
                      style: TextStyle(
                        color: widget.data.color,
                        fontSize: widget.data.fontSize * (widget.data.type == DraggableType.text ? _currentScale : 1.0),
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : widget.data.imagePath != null
                      ? Image.file(
                          File(widget.data.imagePath!),
                          width: 150 * _currentScale,
                          fit: BoxFit.contain,
                        )
                      : const SizedBox.shrink(),
            ),
            Positioned(
              top: -15,
              right: -15,
              child: GestureDetector(
                onTap: widget.onRemove,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, size: 16, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
