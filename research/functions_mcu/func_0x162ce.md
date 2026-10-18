# func_0x162ce

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800162ce) | `0x000162ce` |
| code size | 24 B |
| region | code G |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x162e2 (b, outside function list)
- 0x16326 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x06618` (bl @0x000066ce)
- `func_0x06618` (bl @0x000067e6)
- `func_0x0799c` (bl @0x000079f0)
- `func_0x0e17c` (bl @0x0000e1c2)


## Disassembly

```asm
  162ce:  push {r4, r5, r6, lr}             
  162d0:  mov r2, r0                        
  162d2:  cbnz r1, #0x162e6                 
  162d4:  cmp r2, #0                        
  162d6:  blt #0x162de                      
  162d8:  mvn r6, #0x80000000               
  162dc:  b #0x162e2                        -> 0x162e2 (outside function list)
  162de:  mov.w r6, #-0x80000000            
  162e2:  mov r0, r6                        
  162e4:  b #0x16326                        -> 0x16326 (outside function list)
```
