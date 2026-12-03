#pragma once

class ComputeContext;

namespace HiZ {
	void Initialize(void);
	void Shutdown(void);
	void Generate(ComputeContext& context);
}