import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/data/model/image_full_url.dart';
import 'package:kk_thotix_m3aak/features/product_details/controllers/product_details_controller.dart';
import 'package:kk_thotix_m3aak/common/basewidget/custom_app_bar_widget.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:provider/provider.dart';

class ProductImageScreen extends StatefulWidget {
  final String? title;
  final List<ImageFullUrl>? imageList;
  const ProductImageScreen({super.key, required this.title, required this.imageList});

  @override
  ProductImageScreenState createState() => ProductImageScreenState();
}

class ProductImageScreenState extends State<ProductImageScreen> {
  int? pageIndex;
  PageController? _pageController;

  @override
  void initState() {
    super.initState();
    pageIndex = Provider.of<ProductDetailsController>(context, listen: false).imageSliderIndex ?? 0;
    _pageController = PageController(initialPage: pageIndex??0);

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [

        CustomAppBar(title: widget.title),

        Expanded(
          child: (widget.imageList == null || widget.imageList!.isEmpty)
              ? const Center(child: Icon(Icons.image_not_supported_outlined, size: 48))
              : Stack(children: [
              PhotoViewGallery.builder(
                scrollPhysics: const BouncingScrollPhysics(),
                builder: (BuildContext context, int index) {
                  return PhotoViewGalleryPageOptions(
                    imageProvider: NetworkImage('${widget.imageList![index].path}'),
                    initialScale: PhotoViewComputedScale.contained,
                    heroAttributes: PhotoViewHeroAttributes(tag: index.toString()),
                  );
                },
                backgroundDecoration: BoxDecoration(color: Theme.of(context).highlightColor),
                itemCount: widget.imageList!.length,
                loadingBuilder: (context, event) => Center(
                  child: SizedBox(width: 20.0, height: 20.0,
                    child: CircularProgressIndicator(
                      value: (event != null &&
                              event.expectedTotalBytes != null &&
                              event.expectedTotalBytes! > 0)
                          ? event.cumulativeBytesLoaded / event.expectedTotalBytes!
                          : null,
                        valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
                    ))),
                pageController: _pageController,
                onPageChanged: (int index) {
                  setState(() {
                    pageIndex = index;
                  });
                },
              ),

              (pageIndex ?? 0) > 0 ? Positioned(left: 5, top: 0, bottom: 0,
                child: Container(alignment: Alignment.center,
                  decoration: BoxDecoration(color: Theme.of(context).primaryColor, shape: BoxShape.circle),
                  child: InkWell(
                    onTap: () {
                      if((pageIndex ?? 0) > 0) {
                        _pageController?.animateToPage((pageIndex ?? 0)-1, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
                      }
                    },
                    child: Icon(Icons.chevron_left_outlined, size: 40, color: Theme.of(context).cardColor),
                  ),
                ),
              ) : const SizedBox.shrink(),

              (pageIndex ?? 0) < widget.imageList!.length - 1 ? Positioned(
                right: 5, top: 0, bottom: 0,
                child: Container(alignment: Alignment.center,
                  decoration: BoxDecoration(color: Theme.of(context).primaryColor, shape: BoxShape.circle),
                  child: InkWell(
                    onTap: () {
                      if((pageIndex ?? 0) < widget.imageList!.length - 1) {
                        _pageController?.animateToPage((pageIndex ?? 0)+1, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
                      }
                    },
                    child: Icon(Icons.chevron_right_outlined, size: 40, color: Theme.of(context).cardColor))),
              ) : const SizedBox.shrink(),
            ],
          ),
        ),

      ]),
    );
  }
}

