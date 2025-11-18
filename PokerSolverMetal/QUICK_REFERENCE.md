# Quick Reference Card

## 🚀 Common Commands

```bash
# Testing
make test              # Run all unit tests
make quick-test        # Fast validation

# Performance
make benchmark         # Full benchmarks with Debug Agent
make run-release       # Optimized run

# Development
make debug-mode        # Full diagnostics
make ui                # Launch visual interface

# Build
make build             # Debug build
make release           # Optimized build
make clean             # Clean artifacts

# Info
make info              # System information
make help              # Show all commands
```

## 📚 Documentation Quick Links

| Document | Use When |
|----------|----------|
| [INDEX.md](INDEX.md) | Starting point, navigation |
| [WASM_POSTFLOP_REFERENCE.md](WASM_POSTFLOP_REFERENCE.md) | **Coding algorithms** |
| [LLM_GUIDE.md](LLM_GUIDE.md) | **AI assistance needed** |
| [QUICKSTART.md](QUICKSTART.md) | First time user |
| [AGENTS.md](AGENTS.md) | Using agents |
| [COMPARISON.md](COMPARISON.md) | Metal vs WebGPU |
| [ADVANCED.md](ADVANCED.md) | Optimizing |

## 🤖 Agent Quick Reference

### Debug Agent
```bash
make debug-mode        # Full diagnostics
make benchmark         # Performance tracking
```

**Use for:**
- Finding performance bottlenecks
- Tracking memory leaks
- Validating data integrity
- Generating diagnostic reports

### Test Agent
```bash
make test              # All tests
```

**Use for:**
- Verifying correctness
- Catching regressions
- Validating algorithms
- Performance baselines

### UI Agent
```bash
make ui                # Launch GUI
```

**Use for:**
- Real-time monitoring
- Strategy visualization
- Interactive experimentation
- System diagnostics

## 🔧 Common Tasks

### Add a New Feature
```bash
1. Read WASM_POSTFLOP_REFERENCE.md (if algorithm-related)
2. Read LLM_GUIDE.md (for patterns)
3. Write tests in TestAgent
4. Implement with Debug Agent enabled
5. Run: make test && make benchmark
6. Validate with UI Agent
```

### Debug Performance Issue
```bash
1. make debug-mode
2. Check Debug Agent logs
3. Compare with WASM_POSTFLOP_REFERENCE.md benchmarks
4. Profile with Xcode Instruments (optional)
5. Read ADVANCED.md for optimization techniques
```

### Verify Algorithm Correctness
```bash
1. make test
2. Check Test Agent report
3. Compare results with wasm-postflop
4. Run convergence tests
5. Validate with UI Agent visualization
```

## 📊 Performance Targets

| Problem Size | Target | Notes |
|--------------|--------|-------|
| 100 info sets | 6,500+ iter/s | Small games |
| 1,000 info sets | 4,500+ iter/s | Medium games |
| 10,000 info sets | 1,200+ iter/s | Large games |
| 50,000 info sets | 350+ iter/s | Production size |

## 🎯 Algorithm Checklist

When implementing CFR:
- [ ] Use Discounted CFR (γ=3.0)
- [ ] Reset strategy every power of 4
- [ ] Use Structure of Arrays layout
- [ ] Support 16-bit compression
- [ ] Implement isomorphism reduction
- [ ] Validate with Test Agent
- [ ] Profile with Debug Agent

## 🐛 Troubleshooting

| Issue | Solution |
|-------|----------|
| Tests failing | `make test` → check output |
| Slow performance | `make debug-mode` → check logs |
| Memory issues | Check Debug Agent memory tracking |
| Wrong results | Validate algorithm in WASM_POSTFLOP_REFERENCE.md |
| Build errors | `make clean && make release` |
| UI not launching | Check macOS version (need 13.0+) |

## 📞 Getting Help

**For Humans:**
1. Check [INDEX.md](INDEX.md)
2. Read [QUICKSTART.md](QUICKSTART.md)
3. Search [AGENTS.md](AGENTS.md)

**For LLMs:**
1. Read [WASM_POSTFLOP_REFERENCE.md](WASM_POSTFLOP_REFERENCE.md)
2. Read [LLM_GUIDE.md](LLM_GUIDE.md)
3. Follow proven patterns

## 💡 Quick Tips

### Performance
- Use release build for benchmarks
- Enable 16-bit mode for large games
- Check GPU utilization in Activity Monitor
- Profile with Debug Agent first

### Development
- Run tests frequently (`make test`)
- Use Debug Agent for diagnostics
- Reference wasm-postflop for algorithms
- Visualize with UI Agent

### Debugging
- Start with `make debug-mode`
- Check logs in Debug Agent
- Validate data with agents
- Compare with wasm-postflop results

## 🔑 Key Files

| File | Purpose |
|------|---------|
| `Sources/main.swift` | Entry point |
| `Sources/CFRSolver.swift` | Main algorithm |
| `Sources/Shaders.metal` | GPU kernels |
| `Sources/DebugAgent.swift` | Diagnostics |
| `Sources/TestAgent.swift` | Testing |
| `Sources/UIAgent.swift` | Visualization |

## 📈 Workflow Examples

### Daily Development
```bash
# Morning
make test              # Verify everything works

# Development
# ... make changes ...

# Testing
make test              # Quick validation
make debug-mode        # If issues

# Performance check
make benchmark         # Verify no regressions
```

### Before Commit
```bash
make test              # All tests pass
make benchmark         # Performance OK
make clean             # Clean build
make release           # Release build works
```

### Production Deployment
```bash
make release           # Optimized build
make test              # Final validation
# Copy .build/release/poker-solver
```

---

**Keep this handy! Pin it to your workflow. 📌**
