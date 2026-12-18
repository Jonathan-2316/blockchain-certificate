// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title CertificateRegistry
/// @notice Mencatat hash sertifikat akademik. File PDF dan data pribadi TIDAK disimpan di sini.
contract CertificateRegistry {

    address public admin;

    mapping(address => bool) public isIssuer;

    // Satu catatan sertifikat.
    struct Certificate {
        bytes32 documentHash; // hash PDF / data sertifikat
        bytes32 studentHash;  // hash ID mahasiswa + salt (bukan data asli)
        address issuer;       // wallet yang menerbitkan
        uint256 issuedAt;     // waktu penerbitan (detik); 0 berarti belum ada
        bool revoked;         // true jika sudah dicabut
    }

  
    mapping(bytes32 => Certificate) private certificates;


    enum Status { NotFound, Valid, Revoked }


    event IssuerAdded(address indexed issuer);
    event IssuerRemoved(address indexed issuer);
    event CertificateIssued(bytes32 indexed id, address indexed issuer, bytes32 documentHash);
    event CertificateRevoked(bytes32 indexed id, address indexed issuer);


    modifier onlyAdmin() {
        require(msg.sender == admin, "Bukan admin");
        _;
    }

    modifier onlyIssuer() {
        require(isIssuer[msg.sender], "Bukan issuer");
        _;
    }


    constructor() {
        admin = msg.sender;
    }


    function addIssuer(address issuer) external onlyAdmin {
        require(issuer != address(0), "Alamat kosong");
        isIssuer[issuer] = true;
        emit IssuerAdded(issuer);
    }

    function removeIssuer(address issuer) external onlyAdmin {
        isIssuer[issuer] = false;
        emit IssuerRemoved(issuer);
    }


    function issueCertificate(
        bytes32 id,
        bytes32 documentHash,
        bytes32 studentHash
    ) external onlyIssuer {
        require(documentHash != bytes32(0), "Hash kosong");
        require(certificates[id].issuedAt == 0, "ID sudah dipakai");

        certificates[id] = Certificate({
            documentHash: documentHash,
            studentHash: studentHash,
            issuer: msg.sender,
            issuedAt: block.timestamp,
            revoked: false
        });

        emit CertificateIssued(id, msg.sender, documentHash);
    }

    function revokeCertificate(bytes32 id) external onlyIssuer {
        Certificate storage c = certificates[id];

        require(c.issuedAt != 0, "ID tidak ditemukan");
        require(c.issuer == msg.sender, "Bukan penerbit sertifikat ini");
        require(!c.revoked, "Sudah dicabut");

        c.revoked = true;

        emit CertificateRevoked(id, msg.sender);
    }


    function verifyCertificate(bytes32 id, bytes32 documentHash) external view returns (Status) {
        Certificate storage c = certificates[id];

        if (c.issuedAt == 0 || c.documentHash != documentHash) {
            return Status.NotFound;
        }
        if (c.revoked) {
            return Status.Revoked;
        }
        return Status.Valid;
    }

   
    function getCertificate(bytes32 id)
        external
        view
        returns (
            bytes32 documentHash,
            bytes32 studentHash,
            address issuer,
            uint256 issuedAt,
            bool revoked
        )
    {
        Certificate storage c = certificates[id];
        return (c.documentHash, c.studentHash, c.issuer, c.issuedAt, c.revoked);
    }
}
