package pr2.runtime;

import openfl.display.GradientType;
import openfl.display.Shape;
import openfl.geom.Matrix;

class GpuVectorMeshTest {
	private static var assertions:Int = 0;

	public static function main():Void {
		pr2.DeterministicTestMode.runTest("GpuVectorMeshTest.testSquareArea", testSquareArea);
		pr2.DeterministicTestMode.runTest("GpuVectorMeshTest.testEvenOddHole", testEvenOddHole);
		pr2.DeterministicTestMode.runTest("GpuVectorMeshTest.testNonZeroFillsSameDirectionHole", testNonZeroFillsSameDirectionHole);
		pr2.DeterministicTestMode.runTest("GpuVectorMeshTest.testSelfIntersectingStar", testSelfIntersectingStar);
		pr2.DeterministicTestMode.runTest("GpuVectorMeshTest.testCurvesAndGradients", testCurvesAndGradients);
		pr2.DeterministicTestMode.runTest("GpuVectorMeshTest.testStrokesStayOnCpu", testStrokesStayOnCpu);
		pr2.DeterministicTestMode.runTest("GpuVectorMeshTest.testNoTJunctions", testNoTJunctions);
		pr2.DeterministicTestMode.runTest("GpuVectorMeshTest.testGpuPartKeepsTheWholeArt", testGpuPartKeepsTheWholeArt);
		trace('GpuVectorMeshTest passed $assertions assertions');
	}

	private static function testSquareArea():Void {
		var mesh = GpuVectorMesh.triangulate([[0, 0, 10, 0, 10, 10, 0, 10]], false);
		assertClose(100, area(mesh), "a 10x10 square fills 100 units");
	}

	private static function testEvenOddHole():Void {
		// Outer 10x10 with an inner 4x4 drawn the same direction: even-odd leaves a hole.
		var mesh = GpuVectorMesh.triangulate([[0, 0, 10, 0, 10, 10, 0, 10], [3, 3, 7, 3, 7, 7, 3, 7]], false);
		assertClose(84, area(mesh), "even-odd punches the inner square out");
	}

	private static function testNonZeroFillsSameDirectionHole():Void {
		var mesh = GpuVectorMesh.triangulate([[0, 0, 10, 0, 10, 10, 0, 10], [3, 3, 7, 3, 7, 7, 3, 7]], true);
		assertClose(100, area(mesh), "nonzero keeps a same-direction inner square filled");
		var reversed = GpuVectorMesh.triangulate([[0, 0, 10, 0, 10, 10, 0, 10], [3, 3, 3, 7, 7, 7, 7, 3]], true);
		assertClose(84, area(reversed), "nonzero punches an opposite-direction inner square out");
	}

	private static function testSelfIntersectingStar():Void {
		// Pentagram: even-odd leaves the centre pentagon empty, nonzero fills it.
		var star:Array<Float> = [];
		for (i in 0...5) {
			var angle = -Math.PI / 2 + i * 4 * Math.PI / 5;
			star.push(Math.cos(angle) * 10);
			star.push(Math.sin(angle) * 10);
		}
		var evenOdd = area(GpuVectorMesh.triangulate([star], false));
		var nonZero = area(GpuVectorMesh.triangulate([star], true));
		assertEquals(true, nonZero > evenOdd + 10, "nonzero fills the pentagram centre that even-odd leaves open");
		// Exact areas for a radius-10 pentagram (star outline, and star minus its centre pentagon).
		assertClose(112.257, nonZero, "nonzero pentagram area", 0.01);
		assertClose(77.568, evenOdd, "even-odd pentagram area", 0.01);
	}

	private static function testCurvesAndGradients():Void {
		var source = new Shape();
		source.graphics.beginFill(0xFF0000);
		source.graphics.drawCircle(0, 0, 50);
		source.graphics.endFill();
		var matrix = new Matrix();
		matrix.createGradientBox(100, 100, 0, -50, -50);
		source.graphics.beginGradientFill(GradientType.RADIAL, [0xFFFFFF, 0x000000], [1, 1], [0, 255], matrix);
		source.graphics.moveTo(0, 0);
		source.graphics.curveTo(40, -40, 80, 0);
		source.graphics.lineTo(0, 0);
		source.graphics.endFill();
		var target = new Shape();
		// drawCircle is not converted, so this art stays on the CPU path.
		assertEquals(false, GpuVectorMesh.convert(source.graphics, target.graphics), "drawCircle art keeps its vectors");

		var curves = new Shape();
		curves.graphics.beginGradientFill(GradientType.RADIAL, [0xFFFFFF, 0x000000], [1, 1], [0, 255], matrix);
		curves.graphics.moveTo(0, 0);
		curves.graphics.curveTo(40, -40, 80, 0);
		curves.graphics.lineTo(0, 0);
		curves.graphics.endFill();
		assertEquals(true, GpuVectorMesh.convert(curves.graphics, target.graphics), "curved gradient fills convert");
		var bounds = target.getBounds(target);
		assertClose(0, bounds.x, "mesh keeps the curve's left edge", 0.05);
		assertClose(80, bounds.width, "mesh keeps the curve's width", 0.05);
		assertClose(-20, bounds.y, "flattened curve reaches its apex", 0.1);
	}

	private static function testStrokesStayOnCpu():Void {
		var source = new Shape();
		source.graphics.lineStyle(3, 0x000000);
		source.graphics.beginFill(0xFF0000);
		source.graphics.drawRect(0, 0, 10, 10);
		source.graphics.endFill();
		var target = new Shape();
		assertEquals(false, GpuVectorMesh.convert(source.graphics, target.graphics), "stroked art keeps its vectors");
	}

	private static function testNoTJunctions():Void {
		// An L shape spans two bands of different widths: every vertex lying on a
		// shared row must be a vertex of the triangles on both sides.
		var mesh = GpuVectorMesh.triangulate([[0, 0, 10, 0, 10, 5, 4, 5, 4, 10, 0, 10]], false);
		assertClose(70, area(mesh), "L shape area");
		var rowFive:Array<Float> = [];
		var i = 0;
		while (i < mesh.vertices.length) {
			if (Math.abs(mesh.vertices[i + 1] - 5) < 1e-9) rowFive.push(mesh.vertices[i]);
			i += 2;
		}
		assertEquals(true, rowFive.indexOf(4) >= 0, "the lower band's corner splits the upper band's bottom side");
	}

	private static function testGpuPartKeepsTheWholeArt():Void {
		// The Jigg hat's secondary channel holds its J and outline; the old
		// triangulated mesh dropped most of the J.
		var path = "assets/svg/character/hat/013_jigg/secondary.svg";
		var vector = SvgAsset.create(path);
		var gpu = SvgAsset.createMesh(path);
		var a = vector.getBounds(vector);
		var b = gpu.getBounds(gpu);
		assertClose(a.x, b.x, "GPU part starts where the art does (x)", 0.3);
		assertClose(a.y, b.y, "GPU part starts where the art does (y)", 0.3);
		assertClose(a.width, b.width, "GPU part covers the art's width (plus its 1 px border and rounding)", 0.75);
		assertClose(a.height, b.height, "GPU part covers the art's height (plus its 1 px border and rounding)", 0.75);
	}

	private static function area(mesh:GpuVectorMesh.Mesh):Float {
		var total = 0.0;
		var i = 0;
		while (i < mesh.indices.length) {
			var a = mesh.indices[i] * 2, b = mesh.indices[i + 1] * 2, c = mesh.indices[i + 2] * 2;
			var v = mesh.vertices;
			total += Math.abs((v[b] - v[a]) * (v[c + 1] - v[a + 1]) - (v[c] - v[a]) * (v[b + 1] - v[a + 1])) / 2;
			i += 3;
		}
		return total;
	}

	private static function assertClose(expected:Float, actual:Float, message:String, tolerance:Float = 1e-6):Void {
		assertions++;
		if (Math.abs(expected - actual) > tolerance) throw '$message: expected $expected, got $actual';
	}

	private static function assertEquals<T>(expected:T, actual:T, message:String):Void {
		assertions++;
		if (expected != actual) throw '$message: expected $expected, got $actual';
	}
}
