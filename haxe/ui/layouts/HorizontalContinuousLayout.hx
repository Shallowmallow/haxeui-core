package haxe.ui.layouts;

import haxe.ui.core.Component;
import haxe.ui.geom.Rectangle;
import haxe.ui.geom.Size;

class HorizontalContinuousLayout extends HorizontalLayout {
    public function new() {
        super();
    }

    private override function resizeChildren() {
        //super.resizeChildren
    }

    private override function repositionChildren() {
        if (component.autoWidth == true && !hasConstrainedWidth(component)) {
            super.repositionChildren();
            return;
        }

        var ucx:Float = usableWidth;
        if (ucx <= 0) {
            return;
        }

        // first lets calculate our dimentions without changing anthing for perf
        var ucx:Float = component.componentWidth - (paddingLeft + paddingRight);
        var ucy:Float = component.componentHeight - (paddingTop + paddingBottom);
        var dimensions:Array<Array<ComponentRectangle>> = [];
        var heights:Array<Float> = [];
        var horizontalSpacing = this.horizontalSpacing;

        var row = 0;
        var usedCX:Float = 0;
        var xpos:Float = paddingLeft;
        var ypos:Float = paddingTop;
        var rowCY:Float = 0;
        for (child in component.childComponents) {
            if (child.includeInLayout == false) {
                continue;
            }

            var rc:ComponentRectangle = new ComponentRectangle(child.left, child.top, child.componentWidth, child.componentHeight);
            if (child.percentWidth != null) {
                rc.width = (ucx * child.percentWidth) / 100;
            } else {
                usedCX += horizontalSpacing;
            }
            if (child.percentHeight != null) {
                rc.height = (ucy * child.percentHeight) / 100;
            }
            rc.component = child;
            usedCX += rc.width;

            if (usedCX - horizontalSpacing > ucx) {
                heights.push(rowCY);
                ypos += rowCY + verticalSpacing;
                xpos = paddingLeft;
                usedCX = rc.width + horizontalSpacing;
                rowCY = 0;
                row++;
            }

            if (dimensions.length <= row) {
                dimensions.push([]);
            }

            if (dimensions[row] == null) { // too small to display anything, lets pop our prev row and overwrite with adjusted one column
                ypos -= verticalSpacing;
                row--;
                dimensions[row].pop();
            }

            rc.left = xpos;
            rc.top = ypos;
            dimensions[row].push(rc);
            xpos += rc.width;
            if (rc.height > rowCY) {
                rowCY = rc.height;
            }
        }

        if (rowCY > 0) {
            heights.push(rowCY);
        }

        var additionalSpacing:Array<Null<Float>> = [];
        var frontPadding:Array<Null<Float>> = [];
        var varyingWidths:Null<Bool> = null;
        var evenlySpace = false;
        if (component.style != null && (component.style.justifyContent == "space-evenly" || component.style.justifyContent == "space-around" || component.style.justifyContent == "space-between")) {
            evenlySpace = true;
        }
        // now lets do some spacing calculations based on if we are going to justify the content or not
        var nrow = 0;
        var lastWidth:Null<Float> = null;
        var largestSpacing:Float = 0;
        if (evenlySpace) {
            for (r in dimensions) {
                additionalSpacing.push(0);
                frontPadding.push(0);
                var total:Float = 0;
                for (c in r) {
                    total += c.width;
                    if (lastWidth == null) {
                        lastWidth = c.width;
                        varyingWidths = false;
                    } else if (lastWidth != c.width) {
                        varyingWidths = true;
                    }
                }
                total += horizontalSpacing * (r.length - 1);
                var diff = ucx - total;
                var spacing = diff / (r.length - 1);
                var padding:Float = 0;
                if (r.length <= 1) {
                    spacing = 0;
                    switch (horizontalAlign(r[0].component)) {
                        case "center":
                            padding = (ucx - total) / 2;
                        case "right":
                            padding = ucx - total;
                        case _:
                            padding = 0;                        
                    }
                }
                if (spacing > largestSpacing) {
                    largestSpacing = spacing;
                }
                additionalSpacing[nrow] = spacing;
                frontPadding[nrow] = padding;
                nrow++;
            }
        }

        if (!varyingWidths) {
            for (i in 0...additionalSpacing.length) {
                additionalSpacing[i] = largestSpacing;
                frontPadding[i] = 0;
            }
        }

        // finally lets apply the spacing and component positions
        var x:Int = 0;
        for (r in dimensions) {
            var height:Float = heights[x];
            var rowSpacing = horizontalSpacing;
            if (additionalSpacing[x] != null) {
                rowSpacing += additionalSpacing[x];
            }
            var padding:Float = 0;
            if (frontPadding[x] != null) {
                padding = frontPadding[x];
            }    
            var spaceX:Float = ((r.length - 1) / r.length) * rowSpacing;
            var n:Int = 0;
            for (c in r) {
                switch (verticalAlign(c.component)) {
                    case "center":
                        c.top += (height / 2) - (c.height / 2);
                    case "bottom":
                        c.top += height - c.height;
                    default:
                }

                if (c.component.percentWidth != null) {
                    c.left += n * (rowSpacing - spaceX);
                    c.width -= spaceX;
                } else {
                    c.left += n * rowSpacing;
                }
                c.left += padding;

                c.apply();

                n++;
            }
            x++;
        }
    }

    private override function get_usableSize():Size {
        if (component.autoWidth == true && !hasConstrainedWidth(component)) {
            return super.get_usableSize();
        }

        var ucx:Float = 0;
        if (hasFixedMaxPercentWidth(_component)) {
            ucx = maxPercentWidth(_component);
            ucx -= paddingLeft + paddingRight;
        } else if (hasFixedMaxWidth(_component)) {
            ucx = maxWidth(_component);
            ucx -= paddingLeft + paddingRight;
        } else if (_component.componentWidth != null) {
            ucx = _component.componentWidth;
            ucx -= paddingLeft + paddingRight;
        }

        var ucy:Float = super.get_usableSize().height;
        if (hasFixedMaxPercentHeight(_component)) {
            ucy = maxPercentHeight(_component);
            ucy -= paddingTop + paddingBottom;
        } else if (hasFixedMaxHeight(_component)) {
            ucx = maxHeight(_component);
            ucx -= paddingTop + paddingBottom;
        } else if  (_component.componentHeight != null) {
            ucy = _component.componentHeight;
            ucy -= paddingTop + paddingBottom;
        }
        return new Size(ucx, ucy);
    }

    public override function calcAutoWidth(exclusions:Array<Component> = null):Float {

        var x:Float = 0;
        for (child in component.childComponents) {
            if (child.includeInLayout == false || excluded(exclusions, child) == true) {
                continue;
            }

            if (child.percentWidth == null || minWidth(child) > 0) {
                x += horizontalSpacing + child.componentWidth - marginLeft(child) + marginRight(child);
            }
        }

        var w = x;

        if (hasFixedMinPercentWidth(component) && component.parentComponent != null && component.parentComponent.layout != null) {
            var p = component;
            var min:Float = 0;
            min = (p.parentComponent.layout.usableSize.width * p.style.minPercentWidth) / 100;
            if (min > 0 && w < min) {
                w = min;
            }
        }

        if (hasFixedMaxPercentWidth(component) && component.parentComponent != null && component.parentComponent.layout != null) {
            var p = component;
            var max:Float = 0;
            max = (p.parentComponent.layout.usableSize.width * p.style.maxPercentWidth) / 100;
            if (max > 0 && w > max) {
                w = max;
            }
        }

        if (hasFixedMinWidth(component)) {
            var min = minWidth(component);
            if (w < min) w = min;
        }

        if (hasFixedMaxWidth(component)) {
            var max = maxWidth(component);
            if (w > max) w = max;
        }

        return w;
    }
}

class ComponentRectangle extends Rectangle {
    public var component:Component;

    public function apply() {
        component.moveComponent(left, top);
        component.resizeComponent(width, height);
    }
}