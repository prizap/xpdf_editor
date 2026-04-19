import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import '../widgets/draggable_item.dart';
import '../services/pdf_service.dart';

class PdfEditorScreen extends StatefulWidget {
  final String pdfPath;
  const PdfEditorScreen({super.key, required this.pdfPath});

  @override
  State<PdfEditorScreen> createState() => _PdfEditorScreenState();
}

class _PdfEditorScreenState extends State<PdfEditorScreen> {
  final PdfViewerController _pdfViewerController = PdfViewerController();
  final List<DraggableItemData> _items = [];
  bool _isSaving = false;
  Size _latestViewportSize = Size.zero;

  void _addText() {
    setState(() {
      _items.add(
        DraggableItemData(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          type: DraggableType.text,
          text: 'New Text',
          color: Theme.of(context).colorScheme.primary,
          fontSize: 24.0,
        ),
      );
    });
  }

  Future<void> _addImage() async {
    final result = await FilePicker.pickFiles(type: FileType.image);
    if (result != null && result.files.single.path != null) {
      setState(() {
        _items.add(
          DraggableItemData(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            type: DraggableType.image,
            imagePath: result.files.single.path!,
            scale: 1.0,
          ),
        );
      });
    }
  }

  Future<void> _savePdf(Size viewportSize) async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add some text or images first')),
      );
      return;
    }

    setState(() => _isSaving = true);
    
    try {
      final int pageNumber = _pdfViewerController.pageNumber;
      final scrollOffset = _pdfViewerController.scrollOffset;
      final zoomLevel = _pdfViewerController.zoomLevel;
      
      await PdfService.saveEditedPdf(
        originalPath: widget.pdfPath,
        items: _items,
        pageNumber: pageNumber,
        viewportSize: viewportSize,
        scrollOffset: scrollOffset,
        zoomLevel: zoomLevel,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PDF saved and shared successfully!')),
        );
      }
    } catch (e) {
       if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving PDF: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _editItem(DraggableItemData item) {
    if (item.type == DraggableType.text) {
      _editTextDialog(item);
    } else if (item.type == DraggableType.image) {
      _editImageDialog(item);
    }
  }

  void _editTextDialog(DraggableItemData item) {
    final TextEditingController controller = TextEditingController(text: item.text);
    double tempFontSize = item.fontSize;
    Color tempColor = item.color;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Text Settings'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: controller,
                      decoration: const InputDecoration(labelText: 'Text Content'),
                    ),
                    const SizedBox(height: 16),
                    Text('Font Size: ${tempFontSize.toStringAsFixed(1)}'),
                    Slider(
                      value: tempFontSize,
                      min: 10,
                      max: 100,
                      onChanged: (val) {
                        setDialogState(() => tempFontSize = val);
                      },
                    ),
                    const SizedBox(height: 8),
                    const Text('Color:'),
                    Wrap(
                      spacing: 8,
                      children: [Colors.black, Colors.white, Colors.red, Colors.green, Colors.blue, Colors.purple, Colors.orange]
                          .map((color) => GestureDetector(
                                onTap: () => setDialogState(() => tempColor = color),
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: tempColor == color ? Colors.white : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      item.text = controller.text;
                      item.fontSize = tempFontSize;
                      item.color = tempColor;
                    });
                    Navigator.pop(context);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _editImageDialog(DraggableItemData item) {
    double tempScale = item.scale;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Image Size'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Scale: ${(tempScale * 100).toStringAsFixed(0)}%'),
                  Slider(
                    value: tempScale,
                    min: 0.1,
                    max: 5.0,
                    onChanged: (val) {
                      setDialogState(() => tempScale = val);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      item.scale = tempScale;
                    });
                    Navigator.pop(context);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit PDF'),
        actions: [
          if (_isSaving)
            const Center(child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            ))
          else
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: () => _savePdf(_latestViewportSize),
              tooltip: 'Save PDF',
            ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final viewportSize = Size(constraints.maxWidth, constraints.maxHeight);
          // Update the save icon in AppBar via a workaround? 
          // No, easiest is to just compute viewport height here if needed, but AppBar is constant.
          // Let's just create a Floating Action Button for saving or use a variable.
          
          return Stack(
            children: [
              SfPdfViewer.file(
                File(widget.pdfPath),
                controller: _pdfViewerController,
                canShowScrollHead: false,
                canShowScrollStatus: false,
                pageSpacing: 0,
              ),
              // Overlays
              ..._items.map((item) => DraggableItemWidget(
                key: ValueKey(item.id),
                data: item,
                onPositionChanged: (pos) {
                  item.position = pos;
                },
                onScaleChanged: (scale) {
                  item.scale = scale;
                },
                onRemove: () {
                  setState(() {
                    _items.removeWhere((element) => element.id == item.id);
                  });
                },
                onTap: () => _editItem(item),
              )),
              // Invisible save hook since LayoutBuilder provides constraints
              Positioned(
                top: 0, right: 0,
                child: Offstage(
                  child: Builder(
                    builder: (innerContext) {
                       // We can store viewportSize in the state
                       WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) _latestViewportSize = viewportSize;
                       });
                       return const SizedBox();
                    }
                  ),
                )
              ),
            ],
          );
        }
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'add_text',
            onPressed: _addText,
            tooltip: 'Add Text',
            child: const Icon(Icons.text_fields),
          ),
          const SizedBox(height: 16),
          FloatingActionButton(
            heroTag: 'add_image',
            onPressed: _addImage,
            tooltip: 'Add Image',
            child: const Icon(Icons.image),
          ),
        ],
      ),
    );
  }
}
