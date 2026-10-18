# func_0x06e50

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080006e50) | `0x00006e50` |
| code size | 358 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x2000128b — RAM (r1)
- 0x200012ba — RAM (r1)

## Calls (callees)

- 0x06eb0 (b, outside function list)
- 0x06ede (b, outside function list)
- 0x06f00 (b, outside function list)
- 0x06f4e (b, outside function list)
- 0x06f7c (b, outside function list)
- 0x06f9e (b, outside function list)
- 0x08dc0 (bl, outside function list)
- 0x08dcc (bl, outside function list)
- 0x10e74 (bl, outside function list)
- 0x10e80 (bl, outside function list)
- 0x10f3c (bl, outside function list)
- 0x10f48 (bl, outside function list)
- 0x10fec (bl, outside function list)
- 0x16534 (bl, outside function list)
- 0x16540 (bl, outside function list)

## Callers (callers / xrefs)

- `func_0x0e658` (bl @0x0000e69a)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x06e6c..0x06eae` (66 B); targets from: 0x06e68
- `0x06eae..0x06eb0` (2 B); targets from: 0x06ea8
- `0x06eb0..0x06ec2` (18 B); targets from: 0x06eac
- `0x06ec2..0x06ed4` (18 B); targets from: 0x06ebc
- `0x06ed4..0x06edc` (8 B); targets from: 0x06e9c
- `0x06edc..0x06ede` (2 B); targets from: 0x06ed6
- `0x06ede..0x06ef0` (18 B); targets from: 0x06eda
- `0x06ef0..0x06f00` (16 B); targets from: 0x06eea
- `0x06f00..0x06f4c` (76 B); targets from: 0x06e92, 0x06ed2
- `0x06f4c..0x06f4e` (2 B); targets from: 0x06f46
- `0x06f4e..0x06f60` (18 B); targets from: 0x06f4a
- `0x06f60..0x06f72` (18 B); targets from: 0x06f5a
- `0x06f72..0x06f7a` (8 B); targets from: 0x06f3a
- `0x06f7a..0x06f7c` (2 B); targets from: 0x06f74
- `0x06f7c..0x06f8e` (18 B); targets from: 0x06f78
- `0x06f8e..0x06f9e` (16 B); targets from: 0x06f88
- `0x06f9e..0x06fb6` (24 B); targets from: 0x06f30, 0x06f70

## Disassembly

```asm
  06e50:  push {r4, r5, r6, lr}             
  06e52:  movs r0, #1                       
  06e54:  bl #0x10fec                       -> 0x10fec (outside function list)
  06e58:  bl #0x16534                       -> 0x16534 (outside function list)
  06e5c:  ldr r1, [pc, #0x158]              -> RAM
  06e5e:  ldr r1, [r1, #0x1c]               
  06e60:  subs r4, r0, r1                   
  06e62:  bl #0x16534                       -> 0x16534 (outside function list)
  06e66:  cmp r0, r4                        
  06e68:  bhs #0x6e6c                       
  06e6a:  movs r4, #0                       
  06e6c:  ldr r0, [pc, #0x148]              -> RAM
  06e6e:  ldrb.w r0, [r0, #0x60]            
  06e72:  cbnz r0, #0x6e94                  
  06e74:  movs r0, #1                       
  06e76:  ldr r1, [pc, #0x140]              -> RAM
  06e78:  strb.w r0, [r1, #0x60]            
  06e7c:  strb.w r0, [r1, #0x61]            
  06e80:  ldr r1, [pc, #0x138]              -> RAM
  06e82:  ldr r0, [r1, #4]                  
  06e84:  bl #0x10f3c                       -> 0x10f3c (outside function list)
  06e88:  bl #0x8dc0                        -> 0x08dc0 (outside function list)
  06e8c:  mov r6, r0                        
  06e8e:  bl #0x10e74                       -> 0x10e74 (outside function list)
  06e92:  b #0x6f00                         -> 0x06f00 (outside function list)
  06e94:  ldr r0, [pc, #0x120]              -> RAM
  06e96:  ldrb.w r0, [r0, #0x61]            
  06e9a:  cmp r0, #1                        
  06e9c:  bne #0x6ed4                       
  06e9e:  movs r0, #2                       
  06ea0:  ldr r1, [pc, #0x114]              -> RAM
  06ea2:  strb.w r0, [r1, #0x61]            
  06ea6:  cmp r4, #0x14                     
  06ea8:  blo #0x6eae                       
  06eaa:  movs r5, #0                       
  06eac:  b #0x6eb0                         -> 0x06eb0 (outside function list)
  06eae:  mov r5, r4                        
  06eb0:  bl #0x8dc0                        -> 0x08dc0 (outside function list)
  06eb4:  adds r4, r0, r5                   
  06eb6:  bl #0x8dc0                        -> 0x08dc0 (outside function list)
  06eba:  cmp r0, r4                        
  06ebc:  bls #0x6ec2                       
  06ebe:  mov.w r4, #-1                     
  06ec2:  mov r0, r4                        
  06ec4:  bl #0x10f3c                       -> 0x10f3c (outside function list)
  06ec8:  bl #0x8dc0                        -> 0x08dc0 (outside function list)
  06ecc:  mov r6, r0                        
  06ece:  bl #0x10e74                       -> 0x10e74 (outside function list)
  06ed2:  b #0x6f00                         -> 0x06f00 (outside function list)
  06ed4:  cmp r4, #0x14                     
  06ed6:  blo #0x6edc                       
  06ed8:  movs r5, #0                       
  06eda:  b #0x6ede                         -> 0x06ede (outside function list)
  06edc:  mov r5, r4                        
  06ede:  bl #0x8dc0                        -> 0x08dc0 (outside function list)
  06ee2:  adds r4, r0, r5                   
  06ee4:  bl #0x8dc0                        -> 0x08dc0 (outside function list)
  06ee8:  cmp r0, r4                        
  06eea:  bls #0x6ef0                       
  06eec:  mov.w r4, #-1                     
  06ef0:  mov r0, r4                        
  06ef2:  bl #0x10f3c                       -> 0x10f3c (outside function list)
  06ef6:  bl #0x8dc0                        -> 0x08dc0 (outside function list)
  06efa:  mov r6, r0                        
  06efc:  bl #0x10e74                       -> 0x10e74 (outside function list)
  06f00:  bl #0x16540                       -> 0x16540 (outside function list)
  06f04:  ldr r1, [pc, #0xb0]               -> RAM
  06f06:  ldr r1, [r1, #0x20]               
  06f08:  subs r4, r0, r1                   
  06f0a:  ldr r0, [pc, #0xac]               -> RAM
  06f0c:  ldrb.w r0, [r0, #0x5e]            
  06f10:  cbnz r0, #0x6f32                  
  06f12:  movs r0, #1                       
  06f14:  ldr r1, [pc, #0xa0]               -> RAM
  06f16:  strb.w r0, [r1, #0x5e]            
  06f1a:  strb.w r0, [r1, #0x5f]            
  06f1e:  ldr r1, [pc, #0x9c]               -> RAM
  06f20:  ldr r0, [r1, #8]                  
  06f22:  bl #0x10f48                       -> 0x10f48 (outside function list)
  06f26:  bl #0x8dcc                        -> 0x08dcc (outside function list)
  06f2a:  mov r6, r0                        
  06f2c:  bl #0x10e80                       -> 0x10e80 (outside function list)
  06f30:  b #0x6f9e                         -> 0x06f9e (outside function list)
  06f32:  ldr r0, [pc, #0x84]               -> RAM
  06f34:  ldrb.w r0, [r0, #0x5f]            
  06f38:  cmp r0, #1                        
  06f3a:  bne #0x6f72                       
  06f3c:  movs r0, #2                       
  06f3e:  ldr r1, [pc, #0x78]               -> RAM
  06f40:  strb.w r0, [r1, #0x5f]            
  06f44:  cmp r4, #0x14                     
  06f46:  blo #0x6f4c                       
  06f48:  movs r5, #0                       
  06f4a:  b #0x6f4e                         -> 0x06f4e (outside function list)
  06f4c:  mov r5, r4                        
  06f4e:  bl #0x8dcc                        -> 0x08dcc (outside function list)
  06f52:  adds r4, r0, r5                   
  06f54:  bl #0x8dcc                        -> 0x08dcc (outside function list)
  06f58:  cmp r0, r4                        
  06f5a:  bls #0x6f60                       
  06f5c:  mov.w r4, #-1                     
  06f60:  mov r0, r4                        
  06f62:  bl #0x10f48                       -> 0x10f48 (outside function list)
  06f66:  bl #0x8dcc                        -> 0x08dcc (outside function list)
  06f6a:  mov r6, r0                        
  06f6c:  bl #0x10e80                       -> 0x10e80 (outside function list)
  06f70:  b #0x6f9e                         -> 0x06f9e (outside function list)
  06f72:  cmp r4, #0x14                     
  06f74:  blo #0x6f7a                       
  06f76:  movs r5, #0                       
  06f78:  b #0x6f7c                         -> 0x06f7c (outside function list)
  06f7a:  mov r5, r4                        
  06f7c:  bl #0x8dcc                        -> 0x08dcc (outside function list)
  06f80:  adds r4, r0, r5                   
  06f82:  bl #0x8dcc                        -> 0x08dcc (outside function list)
  06f86:  cmp r0, r4                        
  06f88:  bls #0x6f8e                       
  06f8a:  mov.w r4, #-1                     
  06f8e:  mov r0, r4                        
  06f90:  bl #0x10f48                       -> 0x10f48 (outside function list)
  06f94:  bl #0x8dcc                        -> 0x08dcc (outside function list)
  06f98:  mov r6, r0                        
  06f9a:  bl #0x10e80                       -> 0x10e80 (outside function list)
  06f9e:  bl #0x16534                       -> 0x16534 (outside function list)
  06fa2:  ldr r1, [pc, #0x14]               -> RAM
  06fa4:  str r0, [r1, #0x1c]               
  06fa6:  bl #0x16540                       -> 0x16540 (outside function list)
  06faa:  ldr r1, [pc, #0xc]                -> RAM
  06fac:  str r0, [r1, #0x20]               
  06fae:  movs r0, #0                       
  06fb0:  bl #0x10fec                       -> 0x10fec (outside function list)
  06fb4:  pop {r4, r5, r6, pc}              
  ; --- literal pool @0x06fb8 (2 words) - OUTSIDE function bounds ---
  06fb8:  .word 0x200012ba  ; RAM
  06fbc:  .word 0x2000128b  ; RAM
```
