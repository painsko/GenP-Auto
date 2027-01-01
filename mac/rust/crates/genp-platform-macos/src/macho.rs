//! Minimal Mach-O and universal (FAT) binary reader.
//!
//! Parses the slice table, the load commands (segments, sections,
//! LC_CODE_SIGNATURE) and exposes the code-signing limits section used by
//! hardened runtime binaries. Only little-endian 64-bit thin images are
//! decoded; universal containers may carry any slice type in the table.

use std::fmt;

const MH_MAGIC_64_LE: [u8; 4] = [0xcf, 0xfa, 0xed, 0xfe];
const THIN_MAGIC_32_LE: [u8; 4] = [0xce, 0xfa, 0xed, 0xfe];
const FAT_MAGIC_BE: [u8; 4] = [0xca, 0xfe, 0xba, 0xbe];
const FAT_MAGIC_64_BE: [u8; 4] = [0xca, 0xfe, 0xba, 0xbf];
const THIN_MAGIC_64_BE: [u8; 4] = [0xfe, 0xed, 0xfa, 0xcf];
const THIN_MAGIC_32_BE: [u8; 4] = [0xfe, 0xed, 0xfa, 0xce];

/// LC_SEGMENT (32-bit).
pub const LC_SEGMENT: u32 = 0x1;
/// LC_SEGMENT_64.
pub const LC_SEGMENT_64: u32 = 0x19;
/// LC_CODE_SIGNATURE.
pub const LC_CODE_SIGNATURE: u32 = 0x1d;

/// Section name of the code-signing limits inside `__TEXT`.
pub const CS_LIMITS_SECTION: &str = "__cs_limits";
/// Segment name that carries the code-signing limits section.
pub const TEXT_SEGMENT: &str = "__TEXT";

pub const CPU_TYPE_X86: u32 = 7;
pub const CPU_TYPE_X86_64: u32 = 0x0100_0007;
pub const CPU_TYPE_ARM: u32 = 12;
pub const CPU_TYPE_ARM64: u32 = 0x0100_000c;
pub const CPU_TYPE_ARM64_32: u32 = 0x0200_000c;

/// Error type for Mach-O parsing.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum MachOError {
    /// The file ends before the requested range is complete.
    Truncated { offset: usize, need: usize, have: usize },
    /// The first four bytes are not a Mach-O or FAT magic value.
    UnknownMagic([u8; 4]),
    /// A supported container but an unsupported member or header form.
    Unsupported(&'static str),
    /// A structurally invalid header, load command or slice entry.
    Malformed(String),
}

impl fmt::Display for MachOError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            MachOError::Truncated { offset, need, have } => write!(
                f,
                "truncated Mach-O: need {need} bytes at offset {offset}, have {have}"
            ),
            MachOError::UnknownMagic(m) => write!(
                f,
                "unknown Mach-O magic {:02x}{:02x}{:02x}{:02x}",
                m[0], m[1], m[2], m[3]
            ),
            MachOError::Unsupported(reason) => write!(f, "unsupported Mach-O: {reason}"),
            MachOError::Malformed(reason) => write!(f, "malformed Mach-O: {reason}"),
        }
    }
}

impl std::error::Error for MachOError {}

/// A 64-bit segment command.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Segment {
    pub name: String,
    pub vmaddr: u64,
    pub vmsize: u64,
    pub fileoff: u64,
    pub filesize: u64,
    pub maxprot: u32,
    pub initprot: u32,
    pub flags: u32,
    pub sections: Vec<Section>,
}

/// A 64-bit section header.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Section {
    pub segname: String,
    pub sectname: String,
    pub addr: u64,
    pub size: u64,
    pub offset: u32,
    pub align: u32,
    pub flags: u32,
}

/// The LC_CODE_SIGNATURE data range.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct CodeSignature {
    pub dataoff: u32,
    pub datasize: u32,
}

/// Address and size of the `__TEXT,__cs_limits` section.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SectionRange {
    pub addr: u64,
    pub size: u64,
}

/// A parsed thin (single architecture) Mach-O image.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Thin {
    pub cputype: u32,
    pub cpusubtype: u32,
    pub filetype: u32,
    pub flags: u32,
    pub ncmds: u32,
    pub segments: Vec<Segment>,
    pub sections: Vec<Section>,
    pub code_signature: Option<CodeSignature>,
    pub cs_limits: Option<SectionRange>,
}

impl Thin {
    /// Short architecture name, for example `arm64` or `x86_64`.
    pub fn arch(&self) -> &'static str {
        arch_name(self.cputype, self.cpusubtype)
    }

    /// First section with this segment and section name.
    pub fn section(&self, segname: &str, sectname: &str) -> Option<&Section> {
        self.sections
            .iter()
            .find(|s| s.segname == segname && s.sectname == sectname)
    }
}

/// One entry in the FAT slice table.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FatSlice {
    pub cputype: u32,
    pub cpusubtype: u32,
    pub offset: u64,
    pub size: u64,
    pub align: u32,
}

impl FatSlice {
    /// Short architecture name for the slice type.
    pub fn arch(&self) -> &'static str {
        arch_name(self.cputype, self.cpusubtype)
    }
}

/// Parsed top-level container.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum MachO {
    Thin(Thin),
    Fat(Vec<FatSlice>),
}

impl MachO {
    /// Slice table, also for a thin image (one slice at offset 0).
    pub fn slices(&self, total_size: u64) -> Vec<FatSlice> {
        match self {
            MachO::Thin(thin) => vec![FatSlice {
                cputype: thin.cputype,
                cpusubtype: thin.cpusubtype,
                offset: 0,
                size: total_size,
                align: 0,
            }],
            MachO::Fat(slices) => slices.clone(),
        }
    }

    /// Bytes of slice `index` in the original file buffer.
    pub fn slice_bytes<'a>(&self, bytes: &'a [u8], index: usize) -> Result<&'a [u8], MachOError> {
        let slices = self.slices(bytes.len() as u64);
        let slice = slices.get(index).ok_or_else(|| {
            MachOError::Malformed(format!(
                "slice index {index} out of range (have {})",
                slices.len()
            ))
        })?;
        let start = usize::try_from(slice.offset)
            .map_err(|_| MachOError::Malformed("slice offset overflow".into()))?;
        let len = usize::try_from(slice.size)
            .map_err(|_| MachOError::Malformed("slice size overflow".into()))?;
        let end = start
            .checked_add(len)
            .ok_or_else(|| MachOError::Malformed("slice range overflow".into()))?;
        if end > bytes.len() {
            return Err(MachOError::Truncated {
                offset: start,
                need: len,
                have: bytes.len().saturating_sub(start),
            });
        }
        Ok(&bytes[start..end])
    }

    /// Parse every slice into a [`Thin`] image.
    pub fn thin_slices(&self, bytes: &[u8]) -> Result<Vec<Thin>, MachOError> {
        let mut out = Vec::new();
        for index in 0..self.slices(bytes.len() as u64).len() {
            let raw = self.slice_bytes(bytes, index)?;
            out.push(parse_thin(raw)?);
        }
        Ok(out)
    }
}

/// True when the first bytes are a Mach-O or universal magic value.
pub fn is_macho(bytes: &[u8]) -> bool {
    if bytes.len() < 4 {
        return false;
    }
    matches!(
        &bytes[..4],
        m if m == MH_MAGIC_64_LE
            || m == THIN_MAGIC_32_LE
            || m == FAT_MAGIC_BE
            || m == FAT_MAGIC_64_BE
            || m == THIN_MAGIC_64_BE
            || m == THIN_MAGIC_32_BE
    )
}

/// Short architecture name for a CPU type and subtype pair.
pub fn arch_name(cputype: u32, cpusubtype: u32) -> &'static str {
    match cputype {
        CPU_TYPE_ARM64 => {
            if cpusubtype & 0x00ff_ffff == 0x02 {
                "arm64e"
            } else {
                "arm64"
            }
        }
        CPU_TYPE_X86_64 => "x86_64",
        CPU_TYPE_ARM64_32 => "arm64_32",
        CPU_TYPE_ARM => "arm",
        CPU_TYPE_X86 => "i386",
        _ => "unknown",
    }
}

fn read_u32_le(bytes: &[u8], offset: usize) -> Result<u32, MachOError> {
    let end = offset + 4;
    if end > bytes.len() {
        return Err(MachOError::Truncated {
            offset,
            need: 4,
            have: bytes.len().saturating_sub(offset),
        });
    }
    Ok(u32::from_le_bytes(bytes[offset..end].try_into().unwrap()))
}

fn read_u64_le(bytes: &[u8], offset: usize) -> Result<u64, MachOError> {
    let end = offset + 8;
    if end > bytes.len() {
        return Err(MachOError::Truncated {
            offset,
            need: 8,
            have: bytes.len().saturating_sub(offset),
        });
    }
    Ok(u64::from_le_bytes(bytes[offset..end].try_into().unwrap()))
}

fn read_u32_be(bytes: &[u8], offset: usize) -> Result<u32, MachOError> {
    let end = offset + 4;
    if end > bytes.len() {
        return Err(MachOError::Truncated {
            offset,
            need: 4,
            have: bytes.len().saturating_sub(offset),
        });
    }
    Ok(u32::from_be_bytes(bytes[offset..end].try_into().unwrap()))
}

fn read_u64_be(bytes: &[u8], offset: usize) -> Result<u64, MachOError> {
    let end = offset + 8;
    if end > bytes.len() {
        return Err(MachOError::Truncated {
            offset,
            need: 8,
            have: bytes.len().saturating_sub(offset),
        });
    }
    Ok(u64::from_be_bytes(bytes[offset..end].try_into().unwrap()))
}

fn fixed_name(raw: &[u8]) -> String {
    let len = raw.iter().position(|b| *b == 0).unwrap_or(raw.len());
    String::from_utf8_lossy(&raw[..len]).into_owned()
}

/// Parse a Mach-O or FAT buffer.
pub fn parse(bytes: &[u8]) -> Result<MachO, MachOError> {
    if bytes.len() < 4 {
        return Err(MachOError::Truncated {
            offset: 0,
            need: 4,
            have: bytes.len(),
        });
    }
    let magic: [u8; 4] = bytes[..4].try_into().unwrap();
    if magic == MH_MAGIC_64_LE {
        return Ok(MachO::Thin(parse_thin(bytes)?));
    }
    if magic == FAT_MAGIC_BE || magic == FAT_MAGIC_64_BE {
        return parse_fat(bytes, magic == FAT_MAGIC_64_BE);
    }
    if magic == THIN_MAGIC_32_LE || magic == THIN_MAGIC_32_BE {
        return Err(MachOError::Unsupported("32-bit Mach-O images are not decoded"));
    }
    Err(MachOError::UnknownMagic(magic))
}

fn parse_fat(bytes: &[u8], is_64: bool) -> Result<MachO, MachOError> {
    let count = read_u32_be(bytes, 4)? as usize;
    if count > 64 {
        return Err(MachOError::Malformed(format!(
            "unreasonable FAT slice count: {count}"
        )));
    }
    let entry_size: usize = if is_64 { 32 } else { 20 };
    let mut slices = Vec::with_capacity(count);
    for i in 0..count {
        let base = 8 + i * entry_size;
        let cputype = read_u32_be(bytes, base)?;
        let cpusubtype = read_u32_be(bytes, base + 4)?;
        let (offset, size, align) = if is_64 {
            (
                read_u64_be(bytes, base + 8)?,
                read_u64_be(bytes, base + 16)?,
                read_u32_be(bytes, base + 24)?,
            )
        } else {
            (
                read_u32_be(bytes, base + 8)? as u64,
                read_u32_be(bytes, base + 12)? as u64,
                read_u32_be(bytes, base + 16)?,
            )
        };
        let end = offset
            .checked_add(size)
            .ok_or_else(|| MachOError::Malformed(format!("slice {i} range overflow")))?;
        if end > bytes.len() as u64 {
            return Err(MachOError::Malformed(format!(
                "slice {i} ({offset}+{size}) exceeds file size {}",
                bytes.len()
            )));
        }
        slices.push(FatSlice {
            cputype,
            cpusubtype,
            offset,
            size,
            align,
        });
    }
    Ok(MachO::Fat(slices))
}

/// Parse a thin 64-bit little-endian Mach-O image.
pub fn parse_thin(bytes: &[u8]) -> Result<Thin, MachOError> {
    if bytes.len() < 4 {
        return Err(MachOError::Truncated {
            offset: 0,
            need: 4,
            have: bytes.len(),
        });
    }
    let magic: [u8; 4] = bytes[..4].try_into().unwrap();
    if magic != MH_MAGIC_64_LE {
        return match magic {
            m if m == THIN_MAGIC_32_LE || m == THIN_MAGIC_32_BE => Err(MachOError::Unsupported(
                "32-bit Mach-O images are not decoded",
            )),
            m if m == THIN_MAGIC_64_BE => Err(MachOError::Unsupported(
                "big-endian Mach-O images are not decoded",
            )),
            _ => Err(MachOError::UnknownMagic(magic)),
        };
    }
    if bytes.len() < 32 {
        return Err(MachOError::Truncated {
            offset: 0,
            need: 32,
            have: bytes.len(),
        });
    }
    let cputype = read_u32_le(bytes, 4)?;
    let cpusubtype = read_u32_le(bytes, 8)?;
    let filetype = read_u32_le(bytes, 12)?;
    let ncmds = read_u32_le(bytes, 16)?;
    let sizeofcmds = read_u32_le(bytes, 20)?;
    let flags = read_u32_le(bytes, 24)?;
    let cmds_end = 32usize
        .checked_add(sizeofcmds as usize)
        .ok_or_else(|| MachOError::Malformed("sizeofcmds overflow".into()))?;
    if cmds_end > bytes.len() {
        return Err(MachOError::Truncated {
            offset: 32,
            need: sizeofcmds as usize,
            have: bytes.len().saturating_sub(32),
        });
    }

    let mut segments = Vec::new();
    let mut sections = Vec::new();
    let mut code_signature = None;
    let mut cs_limits = None;
    let mut cursor = 32usize;
    for index in 0..ncmds {
        if cursor + 8 > cmds_end {
            return Err(MachOError::Malformed(format!(
                "load command {index} header exceeds sizeofcmds"
            )));
        }
        let cmd = read_u32_le(bytes, cursor)?;
        let cmdsize = read_u32_le(bytes, cursor + 4)? as usize;
        if cmdsize < 8 || cursor + cmdsize > cmds_end {
            return Err(MachOError::Malformed(format!(
                "load command {index} has invalid size {cmdsize}"
            )));
        }
        match cmd {
            LC_SEGMENT_64 => {
                if cmdsize < 72 {
                    return Err(MachOError::Malformed(format!(
                        "LC_SEGMENT_64 command {index} is too small ({cmdsize})"
                    )));
                }
                let name = fixed_name(&bytes[cursor + 8..cursor + 24]);
                let vmaddr = read_u64_le(bytes, cursor + 24)?;
                let vmsize = read_u64_le(bytes, cursor + 32)?;
                let fileoff = read_u64_le(bytes, cursor + 40)?;
                let filesize = read_u64_le(bytes, cursor + 48)?;
                let maxprot = read_u32_le(bytes, cursor + 56)?;
                let initprot = read_u32_le(bytes, cursor + 60)?;
                let nsects = read_u32_le(bytes, cursor + 64)? as usize;
                let seg_flags = read_u32_le(bytes, cursor + 68)?;
                let needed = 72 + nsects.saturating_mul(80);
                if cmdsize < needed {
                    return Err(MachOError::Malformed(format!(
                        "LC_SEGMENT_64 command {index} lists {nsects} sections but has {cmdsize} bytes"
                    )));
                }
                let mut seg_sections = Vec::with_capacity(nsects);
                for s in 0..nsects {
                    let base = cursor + 72 + s * 80;
                    let section = Section {
                        sectname: fixed_name(&bytes[base..base + 16]),
                        segname: fixed_name(&bytes[base + 16..base + 32]),
                        addr: read_u64_le(bytes, base + 32)?,
                        size: read_u64_le(bytes, base + 40)?,
                        offset: read_u32_le(bytes, base + 48)?,
                        align: read_u32_le(bytes, base + 52)?,
                        flags: read_u32_le(bytes, base + 64)?,
                    };
                    if section.segname == TEXT_SEGMENT && section.sectname == CS_LIMITS_SECTION {
                        cs_limits = Some(SectionRange {
                            addr: section.addr,
                            size: section.size,
                        });
                    }
                    seg_sections.push(section);
                }
                sections.extend(seg_sections.iter().cloned());
                segments.push(Segment {
                    name,
                    vmaddr,
                    vmsize,
                    fileoff,
                    filesize,
                    maxprot,
                    initprot,
                    flags: seg_flags,
                    sections: seg_sections,
                });
            }
            LC_CODE_SIGNATURE => {
                if cmdsize < 16 {
                    return Err(MachOError::Malformed(format!(
                        "LC_CODE_SIGNATURE command {index} is too small ({cmdsize})"
                    )));
                }
                code_signature = Some(CodeSignature {
                    dataoff: read_u32_le(bytes, cursor + 8)?,
                    datasize: read_u32_le(bytes, cursor + 12)?,
                });
            }
            _ => {}
        }
        cursor += cmdsize;
    }

    Ok(Thin {
        cputype,
        cpusubtype,
        filetype,
        flags,
        ncmds,
        segments,
        sections,
        code_signature,
        cs_limits,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn push_u32(out: &mut Vec<u8>, value: u32) {
        out.extend_from_slice(&value.to_le_bytes());
    }

    fn push_u64(out: &mut Vec<u8>, value: u64) {
        out.extend_from_slice(&value.to_le_bytes());
    }

    fn fixed16(name: &str) -> [u8; 16] {
        let mut buf = [0u8; 16];
        let raw = name.as_bytes();
        let len = raw.len().min(16);
        buf[..len].copy_from_slice(&raw[..len]);
        buf
    }

    /// Build a minimal 64-bit Mach-O with __TEXT, __TEXT,__cs_limits and a
    /// code signature load command.
    fn synthetic_thin(cputype: u32) -> Vec<u8> {
        let mut bytes = Vec::new();
        push_u32(&mut bytes, 0xfeed_facf);
        push_u32(&mut bytes, cputype);
        push_u32(&mut bytes, 0);
        push_u32(&mut bytes, 2); // MH_EXECUTE
        push_u32(&mut bytes, 2); // ncmds
        push_u32(&mut bytes, 72 + 80 + 16); // sizeofcmds
        push_u32(&mut bytes, 0x0020_0085);
        push_u32(&mut bytes, 0);

        // LC_SEGMENT_64 __TEXT with one section __cs_limits.
        push_u32(&mut bytes, LC_SEGMENT_64);
        push_u32(&mut bytes, 72 + 80);
        bytes.extend_from_slice(&fixed16("__TEXT"));
        push_u64(&mut bytes, 0x1_0000_0000);
        push_u64(&mut bytes, 0x4000);
        push_u64(&mut bytes, 0);
        push_u64(&mut bytes, 0x4000);
        push_u32(&mut bytes, 5);
        push_u32(&mut bytes, 5);
        push_u32(&mut bytes, 1);
        push_u32(&mut bytes, 0);
        bytes.extend_from_slice(&fixed16(CS_LIMITS_SECTION));
        bytes.extend_from_slice(&fixed16(TEXT_SEGMENT));
        push_u64(&mut bytes, 0x1_0000_0f00);
        push_u64(&mut bytes, 0x100);
        push_u32(&mut bytes, 0x3000);
        push_u32(&mut bytes, 4);
        push_u32(&mut bytes, 0); // reloff
        push_u32(&mut bytes, 0); // nreloc
        push_u32(&mut bytes, 0x8000_0400); // flags
        push_u32(&mut bytes, 0);
        push_u32(&mut bytes, 0);
        push_u32(&mut bytes, 0);

        // LC_CODE_SIGNATURE
        push_u32(&mut bytes, LC_CODE_SIGNATURE);
        push_u32(&mut bytes, 16);
        push_u32(&mut bytes, 0x3800);
        push_u32(&mut bytes, 0x200);

        bytes.resize(0x4000, 0);
        bytes
    }

    #[test]
    fn parses_thin_header_and_segments() {
        let bytes = synthetic_thin(CPU_TYPE_ARM64);
        assert!(is_macho(&bytes));
        let parsed = parse(&bytes).expect("parse");
        let MachO::Thin(thin) = &parsed else {
            panic!("expected thin");
        };
        assert_eq!(thin.arch(), "arm64");
        assert_eq!(thin.ncmds, 2);
        assert_eq!(thin.segments.len(), 1);
        assert_eq!(thin.segments[0].name, "__TEXT");
        assert_eq!(thin.segments[0].sections.len(), 1);
        assert_eq!(
            thin.section(TEXT_SEGMENT, CS_LIMITS_SECTION).map(|s| s.addr),
            Some(0x1_0000_0f00)
        );
        assert_eq!(
            thin.cs_limits,
            Some(SectionRange {
                addr: 0x1_0000_0f00,
                size: 0x100
            })
        );
        assert_eq!(
            thin.code_signature,
            Some(CodeSignature {
                dataoff: 0x3800,
                datasize: 0x200
            })
        );
    }

    #[test]
    fn thin_slice_bytes_cover_whole_file() {
        let bytes = synthetic_thin(CPU_TYPE_X86_64);
        let parsed = parse(&bytes).unwrap();
        let slices = parsed.slices(bytes.len() as u64);
        assert_eq!(slices.len(), 1);
        assert_eq!(slices[0].arch(), "x86_64");
        assert_eq!(parsed.slice_bytes(&bytes, 0).unwrap().len(), bytes.len());
        assert!(parsed.slice_bytes(&bytes, 1).is_err());
    }

    #[test]
    fn parses_universal_container() {
        let arm = synthetic_thin(CPU_TYPE_ARM64);
        let intel = synthetic_thin(CPU_TYPE_X86_64);
        let header_len = 8 + 2 * 20;
        let arm_off = header_len;
        let intel_off = arm_off + arm.len();

        let mut fat = Vec::new();
        fat.extend_from_slice(&FAT_MAGIC_BE);
        fat.extend_from_slice(&2u32.to_be_bytes());
        for (cpu, offset, size) in [
            (CPU_TYPE_ARM64, arm_off, arm.len()),
            (CPU_TYPE_X86_64, intel_off, intel.len()),
        ] {
            fat.extend_from_slice(&cpu.to_be_bytes());
            fat.extend_from_slice(&0u32.to_be_bytes());
            fat.extend_from_slice(&(offset as u32).to_be_bytes());
            fat.extend_from_slice(&(size as u32).to_be_bytes());
            fat.extend_from_slice(&14u32.to_be_bytes());
        }
        fat.extend_from_slice(&arm);
        fat.extend_from_slice(&intel);

        let parsed = parse(&fat).unwrap();
        let MachO::Fat(slices) = &parsed else {
            panic!("expected fat");
        };
        assert_eq!(slices.len(), 2);
        assert_eq!(slices[0].arch(), "arm64");
        assert_eq!(slices[1].arch(), "x86_64");

        let thins = parsed.thin_slices(&fat).unwrap();
        assert_eq!(thins.len(), 2);
        assert_eq!(thins[0].arch(), "arm64");
        assert_eq!(thins[1].arch(), "x86_64");
        assert_eq!(thins[0].cs_limits.unwrap().size, 0x100);
    }

    #[test]
    fn parses_universal_container_64() {
        let arm = synthetic_thin(CPU_TYPE_ARM64);
        let header_len = 8 + 32;
        let mut fat = Vec::new();
        fat.extend_from_slice(&FAT_MAGIC_64_BE);
        fat.extend_from_slice(&1u32.to_be_bytes());
        fat.extend_from_slice(&CPU_TYPE_ARM64.to_be_bytes());
        fat.extend_from_slice(&0u32.to_be_bytes());
        fat.extend_from_slice(&(header_len as u64).to_be_bytes());
        fat.extend_from_slice(&(arm.len() as u64).to_be_bytes());
        fat.extend_from_slice(&14u32.to_be_bytes());
        fat.extend_from_slice(&0u32.to_be_bytes());
        fat.extend_from_slice(&arm);

        let parsed = parse(&fat).unwrap();
        let slices = parsed.slices(fat.len() as u64);
        assert_eq!(slices.len(), 1);
        assert_eq!(slices[0].arch(), "arm64");
        assert_eq!(parsed.thin_slices(&fat).unwrap().len(), 1);
    }

    #[test]
    fn rejects_truncated_and_unknown_input() {
        assert!(matches!(
            parse(&[0u8; 2]),
            Err(MachOError::Truncated { .. })
        ));
        assert!(matches!(parse(b"not a mach-o"), Err(MachOError::UnknownMagic(_))));
        let bytes = synthetic_thin(CPU_TYPE_ARM64);
        assert!(parse(&bytes[..40]).is_err());
        let mut bad = bytes.clone();
        bad[16..20].copy_from_slice(&100u32.to_le_bytes()); // ncmds too large
        assert!(matches!(parse(&bad), Err(MachOError::Malformed(_))));
        assert!(!is_macho(b"\x7fELF"));
    }
}
