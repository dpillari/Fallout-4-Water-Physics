#include "WaterSim.h"

#include <algorithm>
#include <cmath>

namespace wp
{
	WaterSim::WaterSim(const SimSettings& a_settings) :
		_s(a_settings)
	{
		_s.gridSize = std::max(16, _s.gridSize);
		_s.stiffness = std::clamp(_s.stiffness, 0.0f, 2.0f);  // > 2 is unstable
		const auto n = static_cast<std::size_t>(_s.gridSize) * _s.gridSize;
		_h.assign(n, 0.0f);
		_v.assign(n, 0.0f);
		_scratch.assign(n, 0.0f);
		_sponge.assign(n, 1.0f);
		_disp.assign(n, 0.0f);

		// Edge sponge: velocity damping ramps up toward the border so waves
		// fade out instead of bouncing off the edge of the simulated area.
		const int w = std::clamp(_s.spongeWidth, 0, _s.gridSize / 4);
		for (int y = 0; y < _s.gridSize; ++y) {
			for (int x = 0; x < _s.gridSize; ++x) {
				const int edge = std::min({ x, y, _s.gridSize - 1 - x, _s.gridSize - 1 - y });
				if (edge < w) {
					const float t = static_cast<float>(edge) / static_cast<float>(w);  // 0 at border
					_sponge[Idx(x, y)] = 0.80f + 0.20f * t * t;
				}
			}
		}
	}

	float WaterSim::At(const std::vector<float>& a_buf, int a_x, int a_y) const
	{
		a_x = std::clamp(a_x, 0, _s.gridSize - 1);
		a_y = std::clamp(a_y, 0, _s.gridSize - 1);
		return a_buf[Idx(a_x, a_y)];
	}

	bool WaterSim::Recenter(float a_worldX, float a_worldY)
	{
		const float half = 0.5f * _s.gridSize * _s.cellSize;
		const float newOX = std::floor((a_worldX - half) / _s.cellSize) * _s.cellSize;
		const float newOY = std::floor((a_worldY - half) / _s.cellSize) * _s.cellSize;

		if (!_placed) {
			_originX = newOX;
			_originY = newOY;
			_placed = true;
			return true;
		}

		const int dx = static_cast<int>(std::lround((newOX - _originX) / _s.cellSize));
		const int dy = static_cast<int>(std::lround((newOY - _originY) / _s.cellSize));
		if (dx == 0 && dy == 0) {
			return false;
		}

		auto shift = [&](std::vector<float>& a_buf) {
			std::fill(_scratch.begin(), _scratch.end(), 0.0f);
			for (int y = 0; y < _s.gridSize; ++y) {
				const int sy = y + dy;
				if (sy < 0 || sy >= _s.gridSize) continue;
				for (int x = 0; x < _s.gridSize; ++x) {
					const int sx = x + dx;
					if (sx < 0 || sx >= _s.gridSize) continue;
					_scratch[Idx(x, y)] = a_buf[Idx(sx, sy)];
				}
			}
			a_buf.swap(_scratch);
		};
		shift(_h);
		shift(_v);
		if (_f.size() == _h.size()) shift(_f);

		_originX = newOX;
		_originY = newOY;
		return true;
	}

	void WaterSim::Step()
	{
		const int n = _s.gridSize;

		// Velocity update from neighbour average (reads _h only). Interior rows/columns
		// read neighbours directly; only the 1-cell border uses clamped reads.
		auto cell = [&](int x, int y, float avg) {
			const int i = Idx(x, y);
			float     v = _v[i] + (avg - _h[i]) * _s.stiffness;
			v *= _s.damping * _sponge[i];
			_v[i] = v;
			_scratch[i] = avg;
		};
		for (int y = 1; y < n - 1; ++y) {
			const float* up = &_h[Idx(0, y - 1)];
			const float* row = &_h[Idx(0, y)];
			const float* dn = &_h[Idx(0, y + 1)];
			for (int x = 1; x < n - 1; ++x) {
				cell(x, y, 0.25f * (row[x - 1] + row[x + 1] + up[x] + dn[x]));
			}
		}
		auto edge = [&](int x, int y) {
			cell(x, y, 0.25f * (At(_h, x - 1, y) + At(_h, x + 1, y) + At(_h, x, y - 1) + At(_h, x, y + 1)));
		};
		for (int x = 0; x < n; ++x) {
			edge(x, 0);
			edge(x, n - 1);
		}
		for (int y = 1; y < n - 1; ++y) {
			edge(0, y);
			edge(n - 1, y);
		}

		// Height update.
		for (std::size_t i = 0; i < _h.size(); ++i) {
			float h = _h[i] + _v[i];
			h += _s.smoothing * (_scratch[i] - h);
			h *= _s.restore;
			if (!std::isfinite(h)) {  // never let a bad input poison the grid
				h = 0.0f;
				_v[i] = 0.0f;
			}
			_h[i] = SoftClamp(h);
		}
	}

	// Smooth limit: ~linear for small heights, approaches maxHeight without a hard
	// edge (a hard clamp creates flat plateaus with cliff-like borders).
	float WaterSim::SoftClamp(float a_h) const
	{
		// Exactly linear up to 70% of maxHeight (so normal waves keep their volume),
		// then a smooth knee that approaches maxHeight.
		const float m = _s.maxHeight;
		if (m <= 0.0f) return a_h;
		const float knee = 0.7f * m, room = m - knee;
		const float a = std::fabs(a_h);
		if (a <= knee) return a_h;
		return std::copysign(knee + room * std::tanh((a - knee) / room), a_h);
	}

	// Length of the vertical column through a sphere (at horizontal distance^2
	// a_dist2 from its centre) that lies below the water plane.
	float WaterSim::ColumnBelowWater(float a_dist2, float a_r, float a_cz, float a_waterZ)
	{
		const float r2 = a_r * a_r;
		if (a_dist2 >= r2) return 0.0f;
		const float halfChord = std::sqrt(r2 - a_dist2);
		const float bottom = a_cz - halfChord;
		const float top = std::min(a_cz + halfChord, a_waterZ);
		return std::max(0.0f, top - bottom);
	}

	void WaterSim::MoveSphere(const Vec3& a_old, const Vec3& a_new, float a_radius, float a_waterZ, float a_scale)
	{
		if (a_radius <= 0.0f || !_placed) return;

		const float minX = std::min(a_old.x, a_new.x) - a_radius;
		const float maxX = std::max(a_old.x, a_new.x) + a_radius;
		const float minY = std::min(a_old.y, a_new.y) - a_radius;
		const float maxY = std::max(a_old.y, a_new.y) + a_radius;

		const int x0 = std::max(0, static_cast<int>(std::floor((minX - _originX) / _s.cellSize)));
		const int x1 = std::min(_s.gridSize - 1, static_cast<int>(std::floor((maxX - _originX) / _s.cellSize)));
		const int y0 = std::max(0, static_cast<int>(std::floor((minY - _originY) / _s.cellSize)));
		const int y1 = std::min(_s.gridSize - 1, static_cast<int>(std::floor((maxY - _originY) / _s.cellSize)));
		if (x0 > x1 || y0 > y1) return;

		const int b = _s.displacementSoftness > 0.0f
		                  ? std::clamp(static_cast<int>(std::lround(a_radius * _s.displacementSoftness / _s.cellSize)), 1, 8)
		                  : 0;
		const int bx0 = std::max(0, x0 - 2 * b), bx1 = std::min(_s.gridSize - 1, x1 + 2 * b);
		const int by0 = std::max(0, y0 - 2 * b), by1 = std::min(_s.gridSize - 1, y1 + 2 * b);
		for (int y = by0; y <= by1; ++y)
			for (int x = bx0; x <= bx1; ++x) _disp[Idx(x, y)] = 0.0f;

		for (int y = y0; y <= y1; ++y) {
			const float wy = _originY + (y + 0.5f) * _s.cellSize;
			for (int x = x0; x <= x1; ++x) {
				const float wx = _originX + (x + 0.5f) * _s.cellSize;

				const float dOld = (wx - a_old.x) * (wx - a_old.x) + (wy - a_old.y) * (wy - a_old.y);
				const float dNew = (wx - a_new.x) * (wx - a_new.x) + (wy - a_new.y) * (wy - a_new.y);

				// Water returns where the body left, and is pushed away where it arrived.
				_disp[Idx(x, y)] = (ColumnBelowWater(dOld, a_radius, a_old.z, a_waterZ) -
				                    ColumnBelowWater(dNew, a_radius, a_new.z, a_waterZ)) * _s.displacementScale * a_scale;
			}
		}

		// Spread the displacement (volume-preserving box blur, separable, 2 passes) so
		// bodies make smooth mounds/troughs instead of sharp columns.
		for (int pass = 0; pass < 2 && b > 0; ++pass) {
			for (int horiz = 0; horiz < 2; ++horiz) {
				for (int y = by0; y <= by1; ++y) {
					for (int x = bx0; x <= bx1; ++x) {
						float sum = 0.0f;
						for (int k = -b; k <= b; ++k) {
							const int xx = horiz ? x + k : x, yy = horiz ? y : y + k;
							if (xx >= bx0 && xx <= bx1 && yy >= by0 && yy <= by1) sum += _disp[Idx(xx, yy)];
						}
						_scratch[Idx(x, y)] = sum / static_cast<float>(2 * b + 1);
					}
				}
				for (int y = by0; y <= by1; ++y)
					for (int x = bx0; x <= bx1; ++x) _disp[Idx(x, y)] = _scratch[Idx(x, y)];
			}
		}

		for (int y = by0; y <= by1; ++y) {
			for (int x = bx0; x <= bx1; ++x) {
				const float d = _disp[Idx(x, y)];
				if (d != 0.0f) {
					float& h = _h[Idx(x, y)];
					h = SoftClamp(h + d);
				}
			}
		}
	}

	void WaterSim::AddImpulse(float a_worldX, float a_worldY, float a_radius, float a_strength)
	{
		if (a_radius <= 0.0f || !_placed) return;
		const float sigma2 = 0.25f * a_radius * a_radius;
		const int   cx = static_cast<int>(std::floor((a_worldX - _originX) / _s.cellSize));
		const int   cy = static_cast<int>(std::floor((a_worldY - _originY) / _s.cellSize));
		const int   rc = static_cast<int>(std::ceil(a_radius / _s.cellSize));

		for (int y = std::max(0, cy - rc); y <= std::min(_s.gridSize - 1, cy + rc); ++y) {
			for (int x = std::max(0, cx - rc); x <= std::min(_s.gridSize - 1, cx + rc); ++x) {
				const float wx = _originX + (x + 0.5f) * _s.cellSize - a_worldX;
				const float wy = _originY + (y + 0.5f) * _s.cellSize - a_worldY;
				const float d2 = wx * wx + wy * wy;
				if (d2 > a_radius * a_radius) continue;
				_v[Idx(x, y)] += a_strength * std::exp(-d2 / (2.0f * sigma2));
			}
		}
	}

	void WaterSim::AddCrater(float a_worldX, float a_worldY, float a_radius, float a_depth)
	{
		if (a_radius <= 0.0f || !_placed) return;
		// 2D Ricker profile: -D * (1 - r^2/(2s^2)) * exp(-r^2/(2s^2)); integrates to zero.
		const float s = a_radius / 2.0f;  // rim crest sits at r = 2s
		const float s2 = 2.0f * s * s;
		const float reach = 4.0f * s;
		const int   cx = static_cast<int>(std::floor((a_worldX - _originX) / _s.cellSize));
		const int   cy = static_cast<int>(std::floor((a_worldY - _originY) / _s.cellSize));
		const int   rc = static_cast<int>(std::ceil(reach / _s.cellSize));
		for (int y = std::max(0, cy - rc); y <= std::min(_s.gridSize - 1, cy + rc); ++y) {
			for (int x = std::max(0, cx - rc); x <= std::min(_s.gridSize - 1, cx + rc); ++x) {
				const float wx = _originX + (x + 0.5f) * _s.cellSize - a_worldX;
				const float wy = _originY + (y + 0.5f) * _s.cellSize - a_worldY;
				const float q = (wx * wx + wy * wy) / s2;
				if (q > 8.0f) continue;
				float& h = _h[Idx(x, y)];
				h = SoftClamp(h - a_depth * (1.0f - q) * std::exp(-q));
			}
		}
	}

	float WaterSim::SampleHeight(float a_worldX, float a_worldY) const
	{
		if (!_placed) return 0.0f;
		const float gx = (a_worldX - _originX) / _s.cellSize - 0.5f;
		const float gy = (a_worldY - _originY) / _s.cellSize - 0.5f;
		if (gx < 0.0f || gy < 0.0f || gx > _s.gridSize - 1 || gy > _s.gridSize - 1) return 0.0f;

		const int   x = static_cast<int>(gx);
		const int   y = static_cast<int>(gy);
		const float fx = gx - x;
		const float fy = gy - y;
		const float a = At(_h, x, y), b = At(_h, x + 1, y);
		const float c = At(_h, x, y + 1), d = At(_h, x + 1, y + 1);
		return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy;
	}

	Vec3 WaterSim::SampleNormal(float a_worldX, float a_worldY) const
	{
		const float e = _s.cellSize;
		const float dhdx = (SampleHeight(a_worldX + e, a_worldY) - SampleHeight(a_worldX - e, a_worldY)) / (2 * e);
		const float dhdy = (SampleHeight(a_worldX, a_worldY + e) - SampleHeight(a_worldX, a_worldY - e)) / (2 * e);
		const float len = std::sqrt(dhdx * dhdx + dhdy * dhdy + 1.0f);
		return { -dhdx / len, -dhdy / len, 1.0f / len };
	}

	double WaterSim::TotalVolume() const
	{
		double s = 0;
		for (float h : _h) s += h;
		return s * _s.cellSize * _s.cellSize;
	}

	double WaterSim::TotalEnergy() const
	{
		double s = 0;
		for (std::size_t i = 0; i < _h.size(); ++i) s += double(_h[i]) * _h[i] + double(_v[i]) * _v[i];
		return s;
	}

	void WaterSim::Clear()
	{
		std::fill(_h.begin(), _h.end(), 0.0f);
		std::fill(_v.begin(), _v.end(), 0.0f);
	}

	void WaterSim::FoamStep(float a_decay, float a_gain, float a_threshold, float a_spread)
	{
		const int n = _s.gridSize;
		if (_f.size() != _h.size()) { _f.assign(_h.size(), 0.0f); _f2.assign(_h.size(), 0.0f); }
		const int   ox = static_cast<int>(std::lround(_originX / _s.cellSize));
		const int   oy = static_cast<int>(std::lround(_originY / _s.cellSize));
		const float logDecay = std::log(std::clamp(a_decay, 1e-6f, 1.0f));
		for (int y = 0; y < n; ++y) {
			for (int x = 0; x < n; ++x) {
				const int   i = Idx(x, y);
				const float avg = 0.25f * (At(_f, x - 1, y) + At(_f, x + 1, y) + At(_f, x, y - 1) + At(_f, x, y + 1));
				float       f = _f[i] + a_spread * (avg - _f[i]);
				const float speed = std::fabs(_v[i]);
				if (speed > a_threshold) f += a_gain * (speed - a_threshold);
				// Uneven decay (fixed to the world, not the grid): foam dies faster in some
				// spots than others, so a patch tears into lace instead of fading evenly.
				const std::uint32_t wx = static_cast<std::uint32_t>(x + ox), wy = static_cast<std::uint32_t>(y + oy);
				std::uint32_t       hsh = wx * 73856093u ^ wy * 19349663u;
				hsh = (hsh ^ (hsh >> 13)) * 1274126177u;
				const float r = static_cast<float>((hsh >> 8) & 0xFFFF) / 65535.0f;
				f *= std::exp(logDecay * (0.4f + 1.2f * r));
				_f2[i] = std::isfinite(f) ? std::clamp(f, 0.0f, 1.5f) : 0.0f;
			}
		}
		_f.swap(_f2);
	}

	void WaterSim::AddFoam(float a_worldX, float a_worldY, float a_radius, float a_amount)
	{
		AddFoamRing(a_worldX, a_worldY, 0.0f, a_radius, a_amount);
	}

	// Gaussian band of foam at distance a_radius (0 = a soft disc of radius a_width).
	void WaterSim::AddFoamRing(float a_worldX, float a_worldY, float a_radius, float a_width, float a_amount)
	{
		const int n = _s.gridSize;
		if (_f.size() != _h.size()) { _f.assign(_h.size(), 0.0f); _f2.assign(_h.size(), 0.0f); }
		const float w = std::max(a_width, _s.cellSize);
		const float reach = a_radius + 2.0f * w;
		const int   x0 = std::max(0, static_cast<int>((a_worldX - reach - _originX) / _s.cellSize));
		const int   x1 = std::min(n - 1, static_cast<int>((a_worldX + reach - _originX) / _s.cellSize));
		const int   y0 = std::max(0, static_cast<int>((a_worldY - reach - _originY) / _s.cellSize));
		const int   y1 = std::min(n - 1, static_cast<int>((a_worldY + reach - _originY) / _s.cellSize));
		for (int y = y0; y <= y1; ++y) {
			for (int x = x0; x <= x1; ++x) {
				const float cx = _originX + (x + 0.5f) * _s.cellSize - a_worldX;
				const float cy = _originY + (y + 0.5f) * _s.cellSize - a_worldY;
				const float d = (std::sqrt(cx * cx + cy * cy) - a_radius) / w;
				if (d * d > 4.0f) continue;
				float& f = _f[Idx(x, y)];
				f = std::min(1.5f, f + a_amount * std::exp(-d * d));
			}
		}
	}
}
